USE CustomerInsightsDB;
GO

-- Validation: compares current database counts with the expected project results
WITH checks AS (
    SELECT 'stg.orders rows' AS check_name, 2000000 AS expected,
           (SELECT COUNT(*) FROM stg.orders) AS actual
    UNION ALL SELECT 'stg bad dates', 399, (SELECT SUM(bad_date_flag) FROM stg.orders)
    UNION ALL SELECT 'stg unknown customers', 5340, (SELECT SUM(unknown_customer_flag) FROM stg.orders)
    UNION ALL SELECT 'stg quantity fixes', 2006, (SELECT SUM(qty_fixed_flag) FROM stg.orders)
    UNION ALL SELECT 'stg discount fixes', 998, (SELECT SUM(discount_fixed_flag) FROM stg.orders)
    UNION ALL SELECT 'dim_date rows', 1826, (SELECT COUNT(*) FROM dw.dim_date)
    UNION ALL SELECT 'dim_customer rows', 50001, (SELECT COUNT(*) FROM dw.dim_customer)
    UNION ALL SELECT 'dim_product rows', 500, (SELECT COUNT(*) FROM dw.dim_product)
    UNION ALL SELECT 'fact_orders rows', 1999601, (SELECT COUNT(*) FROM dw.fact_orders)
    UNION ALL SELECT 'quarantine rows', 399, (SELECT COUNT(*) FROM dw.quarantine_orders)
    UNION ALL SELECT 'orphan dates', 0,
           (SELECT COUNT(*) FROM dw.fact_orders f LEFT JOIN dw.dim_date d ON d.date_key = f.date_key WHERE d.date_key IS NULL)
    UNION ALL SELECT 'orphan customers', 0,
           (SELECT COUNT(*) FROM dw.fact_orders f LEFT JOIN dw.dim_customer c ON c.customer_key = f.customer_key WHERE c.customer_key IS NULL)
    UNION ALL SELECT 'orphan products', 0,
           (SELECT COUNT(*) FROM dw.fact_orders f LEFT JOIN dw.dim_product p ON p.product_key = f.product_key WHERE p.product_key IS NULL)
    UNION ALL SELECT 'fact NULL status', 717097, (SELECT COUNT(*) FROM dw.fact_orders WHERE order_status IS NULL)
    UNION ALL SELECT 'fact Cancelled', 39763, (SELECT COUNT(*) FROM dw.fact_orders WHERE order_status = 'Cancelled')
    UNION ALL SELECT 'fact Returned', 42117, (SELECT COUNT(*) FROM dw.fact_orders WHERE order_status = 'Returned')
    UNION ALL SELECT 'monthly sales months', 59, (SELECT COUNT(*) FROM dw.vw_monthly_sales)
    UNION ALL SELECT 'RFM segments', 6, (SELECT COUNT(DISTINCT segment) FROM dw.customer_rfm)
)
SELECT check_name, expected, actual,
       CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS result
FROM checks;
GO