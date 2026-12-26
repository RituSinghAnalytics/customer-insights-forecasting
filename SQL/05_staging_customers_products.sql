USE CustomerInsightsDB;
GO

-- ===== stg.customers: deduplicate, standardise, flag problems =====
;WITH dedup AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY customer_id) AS rn
    FROM raw.customers
)
SELECT
    customer_id,
    LTRIM(RTRIM(customer_name)) AS customer_name,
    segment,
    UPPER(LEFT(LTRIM(RTRIM(region)), 1)) + LOWER(SUBSTRING(LTRIM(RTRIM(region)), 2, 50)) AS region,
    city,
    ISNULL(email, 'unknown@missing.com') AS email,
    TRY_CONVERT(DATE, signup_date, 120) AS signup_date,
    CASE WHEN TRY_CAST(credit_limit AS DECIMAL(12,2)) < 0 THEN NULL
         ELSE TRY_CAST(credit_limit AS DECIMAL(12,2)) END AS credit_limit,
    CASE WHEN email IS NULL THEN 1 ELSE 0 END AS email_missing_flag,
    CASE WHEN TRY_CONVERT(DATE, signup_date, 120) IS NULL THEN 1 ELSE 0 END AS bad_date_flag
INTO stg.customers
FROM dedup
WHERE rn = 1;
GO

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT customer_id) AS unique_customers,
       COUNT(DISTINCT region) AS distinct_regions,
       SUM(bad_date_flag) AS bad_dates,
       SUM(CASE WHEN credit_limit IS NULL THEN 1 ELSE 0 END) AS null_credit
FROM stg.customers;
GO

-- ===== stg.products: standardise and impute missing price/cost =====
;WITH base AS (
    SELECT
        product_id,
        LTRIM(RTRIM(product_name)) AS product_name,
        UPPER(LEFT(LTRIM(RTRIM(category)), 1)) + LOWER(SUBSTRING(LTRIM(RTRIM(category)), 2, 50)) AS category,
        NULLIF(TRY_CAST(unit_price AS DECIMAL(10,2)), 0) AS unit_price,
        TRY_CAST(unit_cost AS DECIMAL(10,2)) AS unit_cost
    FROM raw.products
),
stats AS (
    SELECT *,
           AVG(unit_price) OVER (PARTITION BY category) AS cat_avg_price,
           AVG(unit_cost / unit_price) OVER (PARTITION BY category) AS cat_cost_ratio
    FROM base
)
SELECT
    product_id,
    product_name,
    category,
    CAST(COALESCE(unit_price, cat_avg_price) AS DECIMAL(10,2)) AS unit_price,
    CAST(COALESCE(unit_cost, COALESCE(unit_price, cat_avg_price) * cat_cost_ratio) AS DECIMAL(10,2)) AS unit_cost,
    CASE WHEN unit_price IS NULL THEN 1 ELSE 0 END AS price_imputed_flag,
    CASE WHEN unit_cost  IS NULL THEN 1 ELSE 0 END AS cost_imputed_flag
INTO stg.products
FROM stats;
GO

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT category) AS distinct_categories,
       SUM(price_imputed_flag) AS price_imputed,
       SUM(cost_imputed_flag) AS cost_imputed,
       SUM(CASE WHEN unit_price IS NULL OR unit_cost IS NULL THEN 1 ELSE 0 END) AS still_null
FROM stg.products;
GO