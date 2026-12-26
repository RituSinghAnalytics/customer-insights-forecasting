USE CustomerInsightsDB;
GO

CREATE OR ALTER VIEW dw.vw_fact_sales AS
SELECT order_id, date_key, customer_key, product_key, quantity, unit_price,
       discount_pct, revenue, cost, profit,
       ISNULL(order_status, 'Unknown') AS order_status
FROM dw.fact_orders
WHERE ISNULL(order_status, 'Unknown') NOT IN ('Cancelled', 'Returned');
GO

CREATE OR ALTER VIEW dw.vw_monthly_sales AS
SELECT d.[year], d.month_no, d.year_month,
       COUNT(*)        AS orders,
       SUM(f.quantity) AS units,
       SUM(f.revenue)  AS revenue,
       SUM(f.cost)     AS cost,
       SUM(f.profit)   AS profit,
       CAST(100.0 * SUM(f.profit) / NULLIF(SUM(f.revenue), 0) AS DECIMAL(6,2)) AS margin_pct,
       COUNT(DISTINCT NULLIF(f.customer_key, -1)) AS active_customers
FROM dw.vw_fact_sales f
JOIN dw.dim_date d ON d.date_key = f.date_key
GROUP BY d.[year], d.month_no, d.year_month;
GO

DROP TABLE IF EXISTS dw.customer_rfm;
GO

DECLARE @snapshot DATE = '2026-12-01';

;WITH base AS (
    SELECT f.customer_key,
           DATEDIFF(DAY, MAX(d.full_date), @snapshot) AS recency_days,
           COUNT(*)       AS frequency,
           SUM(f.revenue) AS monetary
    FROM dw.vw_fact_sales f
    JOIN dw.dim_date d ON d.date_key = f.date_key
    WHERE f.customer_key <> -1
    GROUP BY f.customer_key
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
           NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
           NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM base
)
SELECT customer_key, recency_days, frequency, monetary,
       r_score, f_score, m_score,
       CASE
         WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
         WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal Customers'
         WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
         WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
         WHEN r_score <= 2 AND f_score <= 2 THEN 'Lost / Hibernating'
         ELSE 'Needs Attention'
       END AS segment
INTO dw.customer_rfm
FROM scored;
GO

-- Check
SELECT segment, COUNT(*) AS customers,
       CAST(AVG(recency_days * 1.0) AS DECIMAL(10,1)) AS avg_recency_days,
       CAST(AVG(frequency * 1.0) AS DECIMAL(10,1))    AS avg_frequency,
       CAST(SUM(monetary) AS DECIMAL(18,0))           AS total_revenue
FROM dw.customer_rfm
GROUP BY segment
ORDER BY total_revenue DESC;