USE CustomerInsightsDB;
GO

-- Batched load (100,000 order_ids per batch) to keep memory usage low
DROP TABLE IF EXISTS stg.orders;
GO

CREATE TABLE stg.orders (
    order_id              BIGINT,
    order_date            DATE,
    customer_id           INT,
    product_id            INT,
    quantity              INT,
    unit_price            DECIMAL(10,2),
    discount_pct          DECIMAL(5,2),
    revenue               DECIMAL(14,2),
    cost                  DECIMAL(14,2),
    order_status          VARCHAR(30),
    bad_date_flag         TINYINT,
    unknown_customer_flag TINYINT,
    qty_fixed_flag        TINYINT,
    discount_fixed_flag   TINYINT
);
GO

DECLARE @start BIGINT = 1, @step BIGINT = 100000, @max BIGINT;
SELECT @max = MAX(order_id) FROM raw.orders;

WHILE @start <= @max
BEGIN
    ;WITH dedup AS (
        SELECT *,
               ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_id) AS rn
        FROM raw.orders
        WHERE order_id >= @start AND order_id < @start + @step
    ),
    typed AS (
        SELECT
            d.order_id,
            COALESCE(TRY_CONVERT(DATE, d.order_date, 120), TRY_CONVERT(DATE, d.order_date, 103)) AS order_date,
            d.customer_id,
            d.product_id,
            ABS(d.quantity) AS quantity,
            CASE WHEN TRY_CAST(d.discount_pct AS DECIMAL(5,2)) BETWEEN 0 AND 100
                 THEN TRY_CAST(d.discount_pct AS DECIMAL(5,2)) ELSE 0 END AS discount_pct,
            UPPER(LEFT(LTRIM(RTRIM(d.order_status)), 1)) + LOWER(SUBSTRING(LTRIM(RTRIM(d.order_status)), 2, 30)) AS order_status,
            CASE WHEN d.quantity < 0 THEN 1 ELSE 0 END AS qty_fixed_flag,
            CASE WHEN TRY_CAST(d.discount_pct AS DECIMAL(5,2)) NOT BETWEEN 0 AND 100 THEN 1 ELSE 0 END AS discount_fixed_flag
        FROM dedup d
        WHERE d.rn = 1
    )
    INSERT INTO stg.orders
    SELECT
        t.order_id,
        CASE WHEN t.order_date > CAST(GETDATE() AS DATE) THEN NULL ELSE t.order_date END,
        CASE WHEN c.customer_id IS NULL THEN NULL ELSE t.customer_id END,
        t.product_id,
        t.quantity,
        p.unit_price,
        t.discount_pct,
        CAST(t.quantity * p.unit_price * (1 - t.discount_pct / 100.0) AS DECIMAL(14,2)),
        CAST(t.quantity * p.unit_cost AS DECIMAL(14,2)),
        t.order_status,
        CASE WHEN t.order_date IS NULL OR t.order_date > CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END,
        CASE WHEN c.customer_id IS NULL THEN 1 ELSE 0 END,
        t.qty_fixed_flag,
        t.discount_fixed_flag
    FROM typed t
    LEFT JOIN stg.customers c ON c.customer_id = t.customer_id
    LEFT JOIN stg.products  p ON p.product_id  = t.product_id;

    PRINT 'Loaded batch starting at order_id ' + CAST(@start AS VARCHAR(20));
    SET @start += @step;
END
GO

SELECT COUNT(*) AS total_rows,
       SUM(bad_date_flag) AS bad_dates,
       SUM(unknown_customer_flag) AS unknown_customers,
       SUM(qty_fixed_flag) AS qty_fixed,
       SUM(discount_fixed_flag) AS discount_fixed,
       COUNT(DISTINCT order_status) AS distinct_status
FROM stg.orders;
GO