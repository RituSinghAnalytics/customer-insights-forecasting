USE CustomerInsightsDB;
GO

-- ===== Customers: 50,000 rows =====
;WITH n AS (
    SELECT TOP (50000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS id
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO raw.customers
SELECT
    id,
    'Customer ' + CAST(id AS VARCHAR(10)),
    CHOOSE(ABS(CHECKSUM(NEWID())) % 4 + 1, 'Hospital','Pharmacy','Distributor','Clinic'),
    CHOOSE(ABS(CHECKSUM(NEWID())) % 5 + 1, 'North','South','East','West','Central'),
    CHOOSE(ABS(CHECKSUM(NEWID())) % 6 + 1, 'Pune','Mumbai','Delhi','Indore','Nagpur','Bengaluru'),
    'customer' + CAST(id AS VARCHAR(10)) + '@example.com',
    CONVERT(VARCHAR(10), DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 1460, '2022-01-01'), 120),
    CAST(ABS(CHECKSUM(NEWID())) % 900000 + 100000 AS VARCHAR(30))
FROM n;
GO

-- Injected data quality problems (customers)
UPDATE raw.customers SET region = LOWER(region)       WHERE customer_id % 33  = 0;  -- inconsistent case
UPDATE raw.customers SET region = region + '  '       WHERE customer_id % 47  = 0;  -- trailing spaces
UPDATE raw.customers SET email = NULL                 WHERE customer_id % 25  = 0;  -- missing emails
UPDATE raw.customers SET signup_date = '31-02-2023'   WHERE customer_id % 101 = 0;  -- invalid date
UPDATE raw.customers SET signup_date = 'N/A'          WHERE customer_id % 151 = 0;  -- text in date column
UPDATE raw.customers SET credit_limit = '-5000'       WHERE customer_id % 211 = 0;  -- negative value
GO

-- Duplicate rows (about 500)
INSERT INTO raw.customers
SELECT * FROM raw.customers WHERE customer_id % 100 = 0;
GO

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT customer_id) AS unique_customers
FROM raw.customers;
GO

-- ===== Products: 500 rows =====
;WITH n AS (
    SELECT TOP (500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS id
    FROM sys.all_objects
)
INSERT INTO raw.products
SELECT
    id,
    'Product ' + CAST(id AS VARCHAR(10)),
    CHOOSE(ABS(CHECKSUM(NEWID())) % 6 + 1, 'Antibiotics','Analgesics','Cardiac','Diabetic','Vitamins','Respiratory'),
    CAST(CAST(ABS(CHECKSUM(NEWID())) % 38000 + 2000 AS DECIMAL(10,2)) / 100 AS VARCHAR(30)),
    NULL
FROM n;
GO

-- unit_cost = 45% to 70% of unit_price
UPDATE raw.products
SET unit_cost = CAST(CAST(unit_price AS DECIMAL(10,2)) * (0.45 + (ABS(CHECKSUM(NEWID())) % 26) / 100.0) AS DECIMAL(10,2));
GO

-- Injected data quality problems (products)
UPDATE raw.products SET category = UPPER(category)         WHERE product_id % 29 = 0;  -- inconsistent case
UPDATE raw.products SET unit_price = '0'                   WHERE product_id % 61 = 0;  -- zero price
UPDATE raw.products SET unit_cost = NULL                   WHERE product_id % 37 = 0;  -- missing cost
UPDATE raw.products SET product_name = ' ' + product_name  WHERE product_id % 43 = 0;  -- leading space
GO

SELECT COUNT(*) AS total_rows,
       SUM(CASE WHEN unit_cost IS NULL THEN 1 ELSE 0 END) AS missing_cost,
       SUM(CASE WHEN unit_price = '0' THEN 1 ELSE 0 END) AS zero_price
FROM raw.products;
GO

-- ===== Orders: 2,000,000 rows =====
;WITH n AS (
    SELECT TOP (2000000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS id
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
    CROSS JOIN sys.all_objects c
)
INSERT INTO raw.orders (order_id, order_date, customer_id, product_id, quantity, unit_price, discount_pct, order_status)
SELECT
    id,
    CONVERT(VARCHAR(10),
        DATEADD(DAY, CAST(1795 * SQRT((ABS(CHECKSUM(NEWID())) % 1000000) / 1000000.0) AS INT), '2022-01-01'), 120),
    ABS(CHECKSUM(NEWID())) % 50000 + 1,
    ABS(CHECKSUM(NEWID())) % 500 + 1,
    ABS(CHECKSUM(NEWID())) % 200 + 1,
    NULL,
    CHOOSE(ABS(CHECKSUM(NEWID())) % 5 + 1, '0','5','10','15','20'),
    CHOOSE(ABS(CHECKSUM(NEWID())) % 20 + 1,
        'Delivered','Delivered','Delivered','Delivered','Delivered','Delivered','Delivered','Delivered','Delivered','Delivered',
        'Delivered','Delivered','Delivered','Delivered','Delivered','Delivered','Delivered',
        'Returned','Cancelled','Pending')
FROM n;
GO

-- Unit price comes from the products table
UPDATE o
SET o.unit_price = p.unit_price
FROM raw.orders o
JOIN raw.products p ON p.product_id = o.product_id;
GO

SELECT COUNT(*) AS total_orders,
       MIN(order_date) AS first_order,
       MAX(order_date) AS last_order
FROM raw.orders;
GO