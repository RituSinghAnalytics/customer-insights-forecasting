USE CustomerInsightsDB;
GO

DROP TABLE IF EXISTS dw.fact_orders;
DROP TABLE IF EXISTS dw.quarantine_orders;
GO

-- Quarantine: orders with invalid or future dates
SELECT *
INTO dw.quarantine_orders
FROM stg.orders
WHERE bad_date_flag = 1;
GO

CREATE TABLE dw.fact_orders (
    order_id              BIGINT        NOT NULL,
    date_key              INT           NOT NULL,
    customer_key          INT           NOT NULL,
    product_key           INT           NULL,
    quantity              INT           NULL,
    unit_price            DECIMAL(10,2) NULL,
    discount_pct          DECIMAL(5,2)  NULL,
    revenue               DECIMAL(14,2) NULL,
    cost                  DECIMAL(14,2) NULL,
    profit                DECIMAL(14,2) NULL,
    order_status          VARCHAR(30)   NULL,
    unknown_customer_flag TINYINT       NULL,
    qty_fixed_flag        TINYINT       NULL,
    discount_fixed_flag   TINYINT       NULL
);
GO

-- Batched load (250,000 order_ids per batch)
DECLARE @start BIGINT = 1, @step BIGINT = 250000, @max BIGINT;
SELECT @max = MAX(order_id) FROM stg.orders;

WHILE @start <= @max
BEGIN
    INSERT INTO dw.fact_orders
    SELECT
        order_id,
        CONVERT(INT, CONVERT(CHAR(8), order_date, 112)),
        ISNULL(customer_id, -1),
        product_id,
        quantity,
        unit_price,
        discount_pct,
        revenue,
        cost,
        revenue - cost,
        order_status,
        unknown_customer_flag,
        qty_fixed_flag,
        discount_fixed_flag
    FROM stg.orders
    WHERE bad_date_flag = 0
      AND order_id >= @start AND order_id < @start + @step;

    PRINT 'Loaded batch starting at order_id ' + CAST(@start AS VARCHAR(20));
    SET @start += @step;
END
GO

-- Orphan checks (all orphan counts should be zero)
SELECT
    (SELECT COUNT(*) FROM dw.fact_orders)         AS fact_rows,
    (SELECT COUNT(*) FROM dw.quarantine_orders)   AS quarantine_rows,
    (SELECT COUNT(*) FROM dw.fact_orders f
       LEFT JOIN dw.dim_date d ON d.date_key = f.date_key
      WHERE d.date_key IS NULL)                   AS orphan_dates,
    (SELECT COUNT(*) FROM dw.fact_orders f
       LEFT JOIN dw.dim_customer c ON c.customer_key = f.customer_key
      WHERE c.customer_key IS NULL)               AS orphan_customers,
    (SELECT COUNT(*) FROM dw.fact_orders f
       LEFT JOIN dw.dim_product p ON p.product_key = f.product_key
      WHERE p.product_key IS NULL)                AS orphan_products,
    (SELECT COUNT(*) FROM dw.fact_orders WHERE revenue IS NULL) AS null_revenue;
GO