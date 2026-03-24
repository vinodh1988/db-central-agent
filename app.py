import os
import re
import threading
import uuid
from urllib.parse import quote_plus

from flask import Flask, flash, redirect, render_template, request, session, url_for
from openai import OpenAI
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError


class ContextStore:
    """In-memory context keyed by the user's Flask session id."""

    def __init__(self) -> None:
        self._contexts = {}
        self._lock = threading.Lock()

    def _session_key(self) -> str:
        key = session.get("context_key")
        if key:
            return key
        key = str(uuid.uuid4())
        session["context_key"] = key
        return key

    def get(self) -> dict:
        key = self._session_key()
        with self._lock:
            return self._contexts.setdefault(
                key,
                {
                    "db_config": None,
                    "schema": "",
                },
            )

    def set_db_config(self, config: dict) -> None:
        key = self._session_key()
        with self._lock:
            ctx = self._contexts.setdefault(key, {"db_config": None, "schema": ""})
            ctx["db_config"] = config

    def set_schema(self, schema: str) -> None:
        key = self._session_key()
        with self._lock:
            ctx = self._contexts.setdefault(key, {"db_config": None, "schema": ""})
            ctx["schema"] = schema

    def clear(self) -> None:
        key = self._session_key()
        with self._lock:
            self._contexts.pop(key, None)


app = Flask(__name__)
app.config["SECRET_KEY"] = os.getenv("FLASK_SECRET_KEY", "dev-change-me")
context_store = ContextStore()

DB_TYPES = {
    "sqlite": {"label": "SQLite", "default_port": ""},
    "postgresql": {"label": "PostgreSQL", "default_port": "5432"},
    "mysql": {"label": "MySQL", "default_port": "3306"},
    "mssql": {"label": "SQL Server", "default_port": "1433"},
    "oracle": {"label": "Oracle", "default_port": "1521"},
}


def build_sqlalchemy_connection(config: dict):
    db_type = config.get("db_type")
    use_ssl = bool(config.get("use_ssl"))

    if db_type == "sqlite":
        sqlite_path = (config.get("sqlite_path") or "").strip()
        if not sqlite_path:
            raise ValueError("SQLite path is required.")
        return f"sqlite+pysqlite:///{sqlite_path}", {}

    host = (config.get("host") or "").strip()
    port = (config.get("port") or "").strip()
    database = (config.get("database") or "").strip()
    username = (config.get("username") or "").strip()
    password = config.get("password") or ""

    if not all([host, port, database, username]):
        raise ValueError("Host, port, database, and username are required for this DB type.")

    username_q = quote_plus(username)
    password_q = quote_plus(password)
    host_q = quote_plus(host)
    database_q = quote_plus(database)

    if db_type == "postgresql":
        return (
            f"postgresql+psycopg2://{username_q}:{password_q}@{host_q}:{port}/{database_q}",
            {"sslmode": "require" if use_ssl else "disable"},
        )
    if db_type == "mysql":
        return (
            f"mysql+pymysql://{username_q}:{password_q}@{host_q}:{port}/{database_q}",
            {"ssl_disabled": not use_ssl},
        )
    if db_type == "mssql":
        driver = quote_plus("ODBC Driver 18 for SQL Server")
        encrypt = "yes" if use_ssl else "no"
        trust_server_certificate = "yes" if use_ssl else "yes"
        return (
            f"mssql+pyodbc://{username_q}:{password_q}@{host_q}:{port}/{database_q}"
            f"?driver={driver}&Encrypt={encrypt}&TrustServerCertificate={trust_server_certificate}",
            {},
        )
    if db_type == "oracle":
        return (
            f"oracle+oracledb://{username_q}:{password_q}@{host_q}:{port}/"
            f"?service_name={database_q}",
            {},
        )

    raise ValueError("Unsupported database type selected.")


def get_openai_client() -> OpenAI:
    api_key = os.getenv("OPENAI_API_KEY")
    if not api_key:
        raise RuntimeError("OPENAI_API_KEY is missing. Please set it in your environment.")
    return OpenAI(api_key=api_key)


def clean_sql(raw_text: str) -> str:
    text_value = raw_text.strip()
    if text_value.startswith("```"):
        text_value = re.sub(r"^```(?:sql)?", "", text_value, flags=re.IGNORECASE).strip()
        text_value = re.sub(r"```$", "", text_value).strip()
    return text_value.rstrip(";")


def generate_sql_from_question(schema: str, question: str, db_type: str) -> str:
    client = get_openai_client()
    model = os.getenv("OPENAI_MODEL", "gpt-4.1-mini")

    prompt = (
        "You are a SQL assistant. Convert user question to ONE SQL query only.\n"
        "Follow these rules exactly:\n"
        "1) Return only SQL text, no explanation.\n"
        "2) Generate READ-ONLY query (SELECT only).\n"
        "3) Respect the provided schema exactly.\n"
        "4) Use syntax compatible with this database dialect: "
        f"{db_type}.\n\n"
        "Schema details:\n"
        f"{schema}\n\n"
        "User question:\n"
        f"{question}"
    )

    response = client.responses.create(
        model=model,
        input=prompt,
        temperature=0.1,
    )

    sql_text = clean_sql(response.output_text or "")
    if not sql_text:
        raise RuntimeError("OpenAI did not return a SQL query.")
    return sql_text


def is_read_only_sql(query: str) -> bool:
    normalized = re.sub(r"/\*.*?\*/", "", query, flags=re.DOTALL)
    normalized = re.sub(r"--.*?$", "", normalized, flags=re.MULTILINE)
    normalized = normalized.strip().lower()

    forbidden = [
        " insert ",
        " update ",
        " delete ",
        " drop ",
        " alter ",
        " truncate ",
        " create ",
        " grant ",
        " revoke ",
        " merge ",
    ]

    padded = f" {normalized} "
    if any(keyword in padded for keyword in forbidden):
        return False

    return normalized.startswith("select") or normalized.startswith("with")


def run_sql_query(sqlalchemy_url: str, sql_query: str, connect_args: dict | None = None):
    engine = create_engine(sqlalchemy_url, pool_pre_ping=True, connect_args=connect_args or {})
    try:
        with engine.connect() as connection:
            result = connection.execute(text(sql_query))
            rows = result.fetchall()
            columns = list(result.keys())
            dict_rows = [dict(zip(columns, row)) for row in rows]
            return columns, dict_rows
    finally:
        engine.dispose()


def test_db_connection(sqlalchemy_url: str, connect_args: dict | None = None) -> None:
    engine = create_engine(sqlalchemy_url, pool_pre_ping=True, connect_args=connect_args or {})
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
    finally:
        engine.dispose()


def parse_schema_tree(schema_text: str):
    tables = []
    table_pattern = re.compile(
        r"create\s+table\s+([\w\"\[\]\.]+)\s*\((.*?)\);",
        flags=re.IGNORECASE | re.DOTALL,
    )

    for match in table_pattern.finditer(schema_text):
        table_name = match.group(1).strip('"[]')
        body = match.group(2)
        columns = []
        constraints = []

        for raw_line in body.splitlines():
            line = raw_line.strip().rstrip(",")
            if not line:
                continue

            upper = line.upper()
            if upper.startswith("CONSTRAINT") or upper.startswith("PRIMARY KEY") or upper.startswith("FOREIGN KEY") or upper.startswith("UNIQUE") or upper.startswith("CHECK"):
                constraints.append(line)
                continue

            parts = line.split()
            if len(parts) >= 2:
                columns.append({"name": parts[0].strip('"[]'), "type": parts[1]})
            else:
                columns.append({"name": line, "type": ""})

        tables.append(
            {
                "name": table_name,
                "columns": columns,
                "constraints": constraints,
            }
        )

    if tables:
        return tables

    fallback_tables = []
    current = None
    for raw_line in schema_text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        if line.lower().startswith("table ") or line.lower().startswith("table:"):
            table_name = re.sub(r"^table\s*:?\s*", "", line, flags=re.IGNORECASE)
            current = {"name": table_name, "columns": [], "constraints": []}
            fallback_tables.append(current)
            continue
        if current is None:
            continue

        if any(token in line.lower() for token in ["foreign key", "primary key", "constraint", "unique", "check"]):
            current["constraints"].append(line)
        else:
            current["columns"].append({"name": line, "type": ""})

    return fallback_tables


def context_data() -> dict:
    return context_store.get()


def build_view_state(
    db_config,
    schema_text,
    question_text="",
    generated_sql="",
    result_columns=None,
    result_rows=None,
    error_message="",
    info_message="",
):
    result_columns = result_columns or []
    result_rows = result_rows or []
    has_config = bool(db_config)
    has_schema = bool((schema_text or "").strip())
    schema_tree = parse_schema_tree(schema_text) if has_schema else []
    schema_locked = has_schema

    return {
        "db_types": DB_TYPES,
        "db_config": db_config or {"db_type": "postgresql"},
        "schema_text": schema_text or "",
        "schema_tree": schema_tree,
        "schema_locked": schema_locked,
        "has_config": has_config,
        "has_schema": has_schema,
        "question_text": question_text,
        "generated_sql": generated_sql,
        "result_columns": result_columns,
        "result_rows": result_rows,
        "error_message": error_message,
        "info_message": info_message,
    }


@app.get("/")
def index():
    ctx = context_data()
    return render_template(
        "index.html",
        **build_view_state(
            db_config=ctx.get("db_config"),
            schema_text=ctx.get("schema") or "",
        ),
    )


@app.post("/save-config")
def save_config():
    db_type = request.form.get("db_type", "").strip().lower()
    if db_type not in DB_TYPES:
        flash("Please select a valid database type.", "error")
        return redirect(url_for("index"))

    config = {
        "db_type": db_type,
        "host": request.form.get("host", "").strip(),
        "port": request.form.get("port", "").strip(),
        "database": request.form.get("database", "").strip(),
        "username": request.form.get("username", "").strip(),
        "password": request.form.get("password", ""),
        "sqlite_path": request.form.get("sqlite_path", "").strip(),
        "use_ssl": request.form.get("use_ssl") == "on",
    }

    try:
        sqlalchemy_url, connect_args = build_sqlalchemy_connection(config)
        test_db_connection(sqlalchemy_url, connect_args)
    except Exception as exc:
        flash(f"Database connection validation failed: {exc}", "error")
        return redirect(url_for("index"))

    context_store.set_db_config(config)
    flash("Database configuration saved and validated for current context.", "success")
    return redirect(url_for("index"))


@app.post("/save-schema")
def save_schema():
    ctx = context_data()
    if not ctx.get("db_config"):
        flash("Save database configuration first. Schema is unlocked only after DB context exists.", "error")
        return redirect(url_for("index"))

    existing_schema = (ctx.get("schema") or "").strip()
    if existing_schema:
        flash("Schema is already locked for this context. Reset context to provide a new schema.", "error")
        return redirect(url_for("index"))

    schema_text = request.form.get("schema_text", "").strip()
    if not schema_text:
        flash("Please paste schema details before saving.", "error")
        return redirect(url_for("index"))

    context_store.set_schema(schema_text)
    flash("Schema saved for current context.", "success")
    return redirect(url_for("index"))


@app.post("/run-query")
def run_query():
    ctx = context_data()
    db_config = ctx.get("db_config")
    schema_text = (ctx.get("schema") or "").strip()
    question = request.form.get("question_text", "").strip()

    generated_sql = ""
    result_columns = []
    result_rows = []
    error_message = ""
    info_message = ""

    if not db_config:
        error_message = "No database configuration found. Save DB configuration first."
    elif not schema_text:
        error_message = "No schema found in current context. Paste and save schema first."
    elif not question:
        error_message = "Please enter a question before running query."

    if not error_message:
        try:
            sqlalchemy_url, connect_args = build_sqlalchemy_connection(db_config)
            generated_sql = generate_sql_from_question(
                schema=schema_text,
                question=question,
                db_type=db_config["db_type"],
            )

            if not is_read_only_sql(generated_sql):
                error_message = "Generated SQL is not read-only. Refusing to execute for safety."
            else:
                result_columns, result_rows = run_sql_query(sqlalchemy_url, generated_sql, connect_args)
                if not result_rows:
                    info_message = "Query ran successfully, but returned no rows."

        except ValueError as exc:
            error_message = f"Configuration issue: {exc}"
        except SQLAlchemyError as exc:
            error_message = f"Database execution failed: {exc}"
        except Exception as exc:
            error_message = f"Failed to process query: {exc}"

    return render_template(
        "index.html",
        **build_view_state(
            db_config=db_config,
            schema_text=schema_text,
            question_text=question,
            generated_sql=generated_sql,
            result_columns=result_columns,
            result_rows=result_rows,
            error_message=error_message,
            info_message=info_message,
        ),
    )


@app.post("/reset-context")
def reset_context():
    context_store.clear()
    flash("Context reset completed. Configure a database to begin again.", "info")
    return redirect(url_for("index"))


if __name__ == "__main__":
    app.run(debug=True)
