USE db_central_demo;

SET NAMES utf8mb4;

INSERT INTO categories (category_name, description) VALUES
('Laptops', 'Portable business and consumer laptops'),
('Monitors', 'Business and gaming displays'),
('Keyboards', 'Mechanical and membrane keyboards'),
('Mice', 'Wireless and wired mice'),
('Storage', 'External and internal storage products'),
('Networking', 'Routers, switches, and network accessories'),
('Printers', 'Office printers and accessories'),
('Audio', 'Headsets, speakers, and microphones'),
('Furniture', 'Office desks, chairs, and accessories'),
('Accessories', 'Adapters, cables, hubs, and small devices');

INSERT INTO suppliers (supplier_code, supplier_name, contact_name, email, phone, country) VALUES
('SUP-001', 'Northwind Devices', 'Arjun Mehta', 'contact@northwinddevices.com', '+1-212-555-0101', 'USA'),
('SUP-002', 'BluePeak Electronics', 'Sara Kim', 'sales@bluepeakelectronics.com', '+1-206-555-0102', 'USA'),
('SUP-003', 'Urban Grid Supply', 'Daniel Clark', 'hello@urbangrid.co', '+44-20-5550-0103', 'UK'),
('SUP-004', 'Orbit Components', 'Mina Farouk', 'orders@orbitcomponents.net', '+971-4-555-0104', 'UAE'),
('SUP-005', 'Sakura Tech Partners', 'Yui Tanaka', 'trade@sakuratech.jp', '+81-3-5550-0105', 'Japan'),
('SUP-006', 'Harbor Source Ltd', 'Priya Rao', 'contact@harborsource.in', '+91-22-5550-0106', 'India'),
('SUP-007', 'Summit Office Systems', 'Noah Peterson', 'sales@summitoffice.com', '+1-303-555-0107', 'USA'),
('SUP-008', 'Continental Industrial', 'Lucas Weber', 'info@continentalindustrial.de', '+49-30-5550-0108', 'Germany'),
('SUP-009', 'Golden State Imports', 'Emily Torres', 'support@goldenstateimports.com', '+1-415-555-0109', 'USA'),
('SUP-010', 'Pacific Trade House', 'Liam Chen', 'trade@pacifictradehouse.sg', '+65-5550-0110', 'Singapore');

INSERT INTO warehouses (warehouse_code, warehouse_name, city, state, country) VALUES
('WH-NY', 'New York Fulfillment Center', 'New York', 'New York', 'USA'),
('WH-TX', 'Dallas Distribution Hub', 'Dallas', 'Texas', 'USA'),
('WH-CA', 'San Jose Tech Warehouse', 'San Jose', 'California', 'USA'),
('WH-IL', 'Chicago Regional Warehouse', 'Chicago', 'Illinois', 'USA'),
('WH-FL', 'Miami Commerce Hub', 'Miami', 'Florida', 'USA');

INSERT INTO customers (
    customer_code,
    first_name,
    last_name,
    email,
    phone,
    customer_segment,
    status,
    created_at
)
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 120
)
SELECT
    CONCAT('CUST-', LPAD(n, 4, '0')),
    ELT(((n - 1) % 15) + 1, 'Ava', 'Noah', 'Mia', 'Liam', 'Sophia', 'Ethan', 'Isabella', 'Mason', 'Charlotte', 'Lucas', 'Amelia', 'Elijah', 'Harper', 'James', 'Evelyn'),
    ELT(((n - 1) % 15) + 1, 'Sharma', 'Johnson', 'Patel', 'Williams', 'Brown', 'Garcia', 'Martinez', 'Nguyen', 'Anderson', 'Thomas', 'Jackson', 'White', 'Harris', 'Martin', 'Lee'),
    CONCAT('customer', LPAD(n, 4, '0'), '@example.com'),
    CONCAT('+1-555-', LPAD(1000 + n, 4, '0')),
    CASE
        WHEN n % 12 = 0 THEN 'Enterprise'
        WHEN n % 4 = 0 THEN 'SMB'
        ELSE 'Retail'
    END,
    CASE WHEN n % 17 = 0 THEN 'Inactive' ELSE 'Active' END,
    TIMESTAMP(DATE_ADD('2023-01-01', INTERVAL n DAY), MAKETIME((n * 3) % 24, (n * 7) % 60, 0))
FROM seq;

INSERT INTO customer_addresses (
    customer_id,
    address_type,
    address_line1,
    address_line2,
    city,
    state,
    postal_code,
    country,
    is_default,
    created_at
)
SELECT
    c.customer_id,
    'Billing',
    CONCAT(100 + c.customer_id, ' Market Street'),
    CONCAT('Suite ', ((c.customer_id - 1) % 20) + 1),
    ELT(((c.customer_id - 1) % 10) + 1, 'New York', 'Dallas', 'Seattle', 'Chicago', 'Miami', 'Austin', 'Phoenix', 'Atlanta', 'Denver', 'Boston'),
    ELT(((c.customer_id - 1) % 10) + 1, 'New York', 'Texas', 'Washington', 'Illinois', 'Florida', 'Texas', 'Arizona', 'Georgia', 'Colorado', 'Massachusetts'),
    LPAD(10000 + c.customer_id, 5, '0'),
    'USA',
    1,
    DATE_ADD(c.created_at, INTERVAL 1 DAY)
FROM customers c;

INSERT INTO customer_addresses (
    customer_id,
    address_type,
    address_line1,
    address_line2,
    city,
    state,
    postal_code,
    country,
    is_default,
    created_at
)
SELECT
    c.customer_id,
    'Shipping',
    CONCAT(500 + c.customer_id, ' Commerce Ave'),
    NULL,
    ELT(((c.customer_id + 2) % 10) + 1, 'San Jose', 'Dallas', 'Seattle', 'Chicago', 'Miami', 'Austin', 'Phoenix', 'Atlanta', 'Denver', 'Boston'),
    ELT(((c.customer_id + 2) % 10) + 1, 'California', 'Texas', 'Washington', 'Illinois', 'Florida', 'Texas', 'Arizona', 'Georgia', 'Colorado', 'Massachusetts'),
    LPAD(20000 + c.customer_id, 5, '0'),
    'USA',
    1,
    DATE_ADD(c.created_at, INTERVAL 2 DAY)
FROM customers c;

INSERT INTO products (
    sku,
    product_name,
    category_id,
    supplier_id,
    unit_price,
    cost_price,
    status,
    created_at
)
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 80
)
SELECT
    CONCAT('SKU-', LPAD(n, 5, '0')),
    CONCAT(
        ELT(((n - 1) % 10) + 1, 'Pro', 'Ultra', 'Smart', 'Prime', 'Edge', 'Core', 'Vision', 'Flex', 'Pulse', 'Nimbus'),
        ' ',
        ELT(((n + 2) % 10) + 1, 'Laptop', 'Monitor', 'Keyboard', 'Mouse', 'Drive', 'Router', 'Printer', 'Headset', 'Desk', 'Hub'),
        ' ',
        100 + n
    ),
    ((n - 1) % 10) + 1,
    ((n - 1) % 10) + 1,
    ROUND(35 + (n * 7.85), 2),
    ROUND((35 + (n * 7.85)) * 0.72, 2),
    CASE WHEN n % 19 = 0 THEN 'Discontinued' ELSE 'Active' END,
    DATE_ADD('2023-02-01', INTERVAL n DAY)
FROM seq;

INSERT INTO orders (
    order_number,
    customer_id,
    billing_address_id,
    shipping_address_id,
    order_date,
    order_status,
    subtotal_amount,
    tax_amount,
    shipping_amount,
    discount_amount,
    total_amount,
    notes
)
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 320
)
SELECT
    CONCAT('ORD-', DATE_FORMAT(DATE_ADD('2024-01-01', INTERVAL FLOOR((n - 1) / 8) DAY), '%Y%m%d'), '-', LPAD(n, 5, '0')),
    ((n - 1) % 120) + 1,
    (
        SELECT ca.address_id
        FROM customer_addresses ca
        WHERE ca.customer_id = ((n - 1) % 120) + 1
          AND ca.address_type = 'Billing'
        ORDER BY ca.address_id
        LIMIT 1
    ),
    (
        SELECT ca.address_id
        FROM customer_addresses ca
        WHERE ca.customer_id = ((n - 1) % 120) + 1
          AND ca.address_type = 'Shipping'
        ORDER BY ca.address_id
        LIMIT 1
    ),
    TIMESTAMP(DATE_ADD('2024-01-01', INTERVAL FLOOR((n - 1) / 8) DAY), MAKETIME((n * 2) % 24, (n * 7) % 60, 0)),
    CASE
        WHEN n % 21 = 0 THEN 'Cancelled'
        WHEN n % 7 = 0 THEN 'Delivered'
        WHEN n % 5 = 0 THEN 'Shipped'
        WHEN n % 3 = 0 THEN 'Confirmed'
        ELSE 'Pending'
    END,
    0.00,
    0.00,
    0.00,
    0.00,
    0.00,
    CASE WHEN n % 9 = 0 THEN 'Priority customer requested fast handling' ELSE 'Standard fulfillment workflow' END
FROM seq;

INSERT INTO order_items (
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_amount,
    line_total
)
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 960
)
SELECT
    FLOOR((n - 1) / 3) + 1,
    ((n * 7 - 1) % 80) + 1,
    ((n - 1) % 5) + 1,
    p.unit_price,
    CASE WHEN n % 11 = 0 THEN ROUND(p.unit_price * 0.10, 2) ELSE 0.00 END,
    ROUND((((n - 1) % 5) + 1) * p.unit_price - CASE WHEN n % 11 = 0 THEN p.unit_price * 0.10 ELSE 0.00 END, 2)
FROM seq
JOIN products p ON p.product_id = ((n * 7 - 1) % 80) + 1;

UPDATE orders o
JOIN (
    SELECT
        oi.order_id,
        ROUND(SUM(oi.line_total), 2) AS subtotal,
        ROUND(SUM(oi.line_total) * 0.08, 2) AS tax_amount,
        CASE WHEN MOD(oi.order_id, 6) = 0 THEN 0.00 ELSE ROUND(6 + MOD(oi.order_id, 5) * 2.5, 2) END AS shipping_amount,
        CASE WHEN MOD(oi.order_id, 10) = 0 THEN ROUND(SUM(oi.line_total) * 0.05, 2) ELSE 0.00 END AS discount_amount
    FROM order_items oi
    GROUP BY oi.order_id
) x ON x.order_id = o.order_id
SET
    o.subtotal_amount = x.subtotal,
    o.tax_amount = x.tax_amount,
    o.shipping_amount = x.shipping_amount,
    o.discount_amount = x.discount_amount,
    o.total_amount = ROUND(x.subtotal + x.tax_amount + x.shipping_amount - x.discount_amount, 2);

INSERT INTO payments (
    order_id,
    payment_method,
    payment_status,
    paid_amount,
    payment_date,
    transaction_reference
)
SELECT
    o.order_id,
    ELT((o.order_id % 4) + 1, 'Card', 'Bank Transfer', 'UPI', 'Wallet'),
    CASE
        WHEN o.order_status = 'Cancelled' THEN 'Refunded'
        WHEN o.order_id % 13 = 0 THEN 'Failed'
        WHEN o.order_id % 4 = 0 THEN 'Pending'
        ELSE 'Paid'
    END,
    CASE
        WHEN o.order_status = 'Cancelled' THEN ROUND(o.total_amount * 0.95, 2)
        WHEN o.order_id % 13 = 0 THEN 0.00
        WHEN o.order_id % 4 = 0 THEN ROUND(o.total_amount * 0.50, 2)
        ELSE o.total_amount
    END,
    DATE_ADD(o.order_date, INTERVAL (o.order_id % 3) DAY),
    CONCAT('TXN-', LPAD(o.order_id, 8, '0'))
FROM orders o;

INSERT INTO shipments (
    shipment_number,
    order_id,
    warehouse_id,
    carrier_name,
    tracking_number,
    shipped_date,
    delivered_date,
    shipment_status
)
SELECT
    CONCAT('SHP-', LPAD(o.order_id, 8, '0')),
    o.order_id,
    (o.order_id % 5) + 1,
    ELT((o.order_id % 4) + 1, 'DHL', 'FedEx', 'UPS', 'BlueDart'),
    CONCAT('TRK', LPAD(o.order_id * 17, 10, '0')),
    DATE_ADD(o.order_date, INTERVAL 1 + (o.order_id % 4) DAY),
    CASE
        WHEN o.order_status = 'Delivered' THEN DATE_ADD(o.order_date, INTERVAL 5 + (o.order_id % 4) DAY)
        ELSE NULL
    END,
    CASE
        WHEN o.order_status = 'Delivered' THEN 'Delivered'
        WHEN o.order_status = 'Shipped' THEN 'In Transit'
        WHEN o.order_status = 'Confirmed' THEN 'Packed'
        ELSE 'Packed'
    END
FROM orders o
WHERE o.order_status IN ('Confirmed', 'Shipped', 'Delivered');

INSERT INTO inventory_movements (
    product_id,
    warehouse_id,
    movement_type,
    quantity_change,
    movement_date,
    reference_type,
    reference_id,
    notes
)
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 500
)
SELECT
    ((n * 9 - 1) % 80) + 1,
    ((n - 1) % 5) + 1,
    CASE
        WHEN n % 9 = 0 THEN 'ADJUSTMENT'
        WHEN n % 2 = 0 THEN 'OUT'
        ELSE 'IN'
    END,
    CASE
        WHEN n % 9 = 0 THEN CASE WHEN n % 18 = 0 THEN -3 ELSE 4 END
        WHEN n % 2 = 0 THEN -1 * (((n - 1) % 6) + 1)
        ELSE ((n - 1) % 12) + 5
    END,
    TIMESTAMP(DATE_ADD('2024-01-01', INTERVAL FLOOR((n - 1) / 6) DAY), MAKETIME((n * 3) % 24, (n * 5) % 60, 0)),
    CASE
        WHEN n % 9 = 0 THEN 'Audit'
        WHEN n % 2 = 0 THEN 'Sale'
        WHEN n % 5 = 0 THEN 'Return'
        ELSE 'Purchase'
    END,
    CASE WHEN n % 2 = 0 THEN ((n - 1) % 320) + 1 ELSE NULL END,
    CASE
        WHEN n % 9 = 0 THEN 'Cycle count adjustment'
        WHEN n % 2 = 0 THEN 'Allocated to customer order'
        WHEN n % 5 = 0 THEN 'Customer return restocked'
        ELSE 'Supplier replenishment received'
    END
FROM seq;

SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'customer_addresses', COUNT(*) FROM customer_addresses
UNION ALL
SELECT 'categories', COUNT(*) FROM categories
UNION ALL
SELECT 'suppliers', COUNT(*) FROM suppliers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'warehouses', COUNT(*) FROM warehouses
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'payments', COUNT(*) FROM payments
UNION ALL
SELECT 'shipments', COUNT(*) FROM shipments
UNION ALL
SELECT 'inventory_movements', COUNT(*) FROM inventory_movements;