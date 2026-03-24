# db-central

`db-central` is a Flask web app that converts natural-language questions into SQL using OpenAI, executes the generated query on your configured relational database, and displays results in a styled table.

## Features

- Multi-RDBMS support through SQLAlchemy:
  - SQLite
  - PostgreSQL
  - MySQL
  - SQL Server
  - Oracle
- Non-SSL connections are supported by default.
- SSL/TLS can be enabled explicitly from the UI when required by the target database.
- Save and validate database connection configuration for current app context.
- Step-based workflow guardrails:
  - Schema entry unlocks only after DB context is available.
  - Querying unlocks only after schema is saved.
- One-time schema lock per context (reset context to provide a new schema).
- Parsed schema tree rendering (tables, columns, constraints).
- Ask human-readable questions and generate SQL with OpenAI.
- Show generated SQL before/with execution results.
- Safety gate for read-only SQL execution.
- User-friendly error messages when generation or execution fails.

## Quick Start

1. Create and activate a virtual environment.
2. Install dependencies:

```bash
pip install -r requirements.txt
```

3. Create `.env` from `.env.example` and set values:

```bash
OPENAI_API_KEY=your_key
OPENAI_MODEL=gpt-4.1-mini
FLASK_SECRET_KEY=your_secret
```

4. Run the app:

```bash
flask --app app run --debug
```

Open `http://127.0.0.1:5000`.

## Usage Flow

1. Configure DB and click **Validate And Save DB Context**.
2. Paste schema and click **Save And Lock Schema**.
3. Review parsed **Schema Tree**.
4. Ask your question and click **Generate SQL And Run**.
5. Use **Reset Context** to start over with a new config/schema.

## Notes

- Current context is stored in memory per Flask session. Restarting the server clears context.
- SQL execution is limited to read-only style queries (`SELECT` / `WITH`) for safety.
- For SQL Server, install `ODBC Driver 18 for SQL Server` on your machine.
