USE CustomerInsightsDB;
GO

-- 1) Mixed date formats (dd/mm/yyyy)
UPDATE raw.orders
SET order_date = CONVERT(VARCHAR(10), CAST(order_date AS DATE), 103)
WHERE order_id % 53 = 0;

-- 2) Negative quantity
UPDATE raw.orders SET quantity = -quantity WHERE order_id % 997 = 0;

-- 3) Missing customer_id
UPDATE raw.orders SET customer_id = NULL WHERE order_id % 499 = 0;

-- 4) Orphan customer_id (does not exist in the customers table)
UPDATE raw.orders SET customer_id = 99999 WHERE order_id % 1499 = 0;

-- 5) Invalid discount
UPDATE raw.orders SET discount_pct = '150' WHERE order_id % 2003 = 0;

-- 6) Inconsistent order_status
UPDATE raw.orders SET order_status = LOWER(order_status) WHERE order_id % 31 = 0;
UPDATE raw.orders SET order_status = order_status + ' '  WHERE order_id % 41 = 0;

-- 7) Future-dated orders
UPDATE raw.orders SET order_date = '2027-03-15' WHERE order_id % 5003 = 0;

-- 8) Text in price column
UPDATE raw.orders SET unit_price = 'N/A' WHERE order_id % 3001 = 0;
GO

-- 9) Duplicate orders (about 20,000)
INSERT INTO raw.orders
SELECT * FROM raw.orders WHERE order_id % 100 = 0;
GO

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id) AS unique_orders,
       SUM(CASE WHEN quantity < 0 THEN 1 ELSE 0 END) AS negative_qty,
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer,
       SUM(CASE WHEN unit_price = 'N/A' THEN 1 ELSE 0 END) AS bad_price
FROM raw.orders;
GO