USE CustomerInsightsDB;
GO

-- ===== dim_date (2022-01-01 to 2026-12-31, 1,826 rows) =====
;WITH n AS (
    SELECT TOP (1826) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), d.dt, 112)) AS date_key,
    d.dt                                      AS full_date,
    YEAR(d.dt)                                AS [year],
    DATEPART(QUARTER, d.dt)                   AS quarter_no,
    'Q' + CAST(DATEPART(QUARTER, d.dt) AS VARCHAR(1)) AS quarter_name,
    MONTH(d.dt)                               AS month_no,
    DATENAME(MONTH, d.dt)                     AS month_name,
    FORMAT(d.dt, 'yyyy-MM')                   AS year_month,
    DATENAME(WEEKDAY, d.dt)                   AS day_name,
    CASE WHEN DATEPART(WEEKDAY, d.dt) IN (1,7) THEN 1 ELSE 0 END AS is_weekend
INTO dw.dim_date
FROM n
CROSS APPLY (SELECT DATEADD(DAY, n.i, CAST('2022-01-01' AS DATE)) AS dt) d;
GO

-- ===== dim_customer =====
SELECT customer_id AS customer_key, customer_name, segment, region, city,
       email, signup_date, credit_limit
INTO dw.dim_customer
FROM stg.customers;
GO

-- SELECT INTO keeps NOT NULL columns, so allow NULLs before adding the Unknown member
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += 'ALTER TABLE dw.dim_customer ALTER COLUMN [' + c.name + '] '
             + t.name
             + CASE WHEN t.name IN ('varchar','nvarchar','char','nchar')
                    THEN '(' + CASE WHEN c.max_length = -1 THEN 'MAX'
                                    WHEN t.name LIKE 'n%' THEN CAST(c.max_length/2 AS VARCHAR(10))
                                    ELSE CAST(c.max_length AS VARCHAR(10)) END + ')'
                    WHEN t.name IN ('decimal','numeric')
                    THEN '(' + CAST(c.precision AS VARCHAR(5)) + ',' + CAST(c.scale AS VARCHAR(5)) + ')'
                    ELSE '' END
             + ' NULL;' + CHAR(10)
FROM sys.columns c
JOIN sys.types t ON t.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('dw.dim_customer')
  AND c.is_nullable = 0
  AND c.name <> 'customer_key';
EXEC sp_executesql @sql;
GO

-- customer_key = -1 is the Unknown customer
INSERT INTO dw.dim_customer
VALUES (-1, 'Unknown Customer', 'Unknown', 'Unknown', 'Unknown', NULL, NULL, NULL);
GO

-- ===== dim_product =====
SELECT product_id AS product_key, product_name, category, unit_price, unit_cost
INTO dw.dim_product
FROM stg.products;
GO

SELECT (SELECT COUNT(*) FROM dw.dim_date)     AS date_rows,
       (SELECT COUNT(*) FROM dw.dim_customer) AS customer_rows,
       (SELECT COUNT(*) FROM dw.dim_product)  AS product_rows;
GO