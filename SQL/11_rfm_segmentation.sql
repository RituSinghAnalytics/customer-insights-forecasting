USE CustomerInsightsDB;
GO

-- RFM on sales view (Cancelled/Returned excluded), unknown customer (-1) excluded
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
GO