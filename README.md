# Customer Insights & Forecasting

End-to-end analytics portfolio project: SQL Server data warehouse, RFM customer segmentation, Python revenue forecasting, and a 4-page Power BI dashboard.

> **Note:** This is a personal portfolio project built on a sample dataset that I generated myself (synthetic). It does not use any real company or customer data. All figures and results are illustrative.

## Project overview

- Generated a sample dataset of 50,000 customers (plus injected duplicates), 500 products and 2M orders (2022-01-01 to 2026-11-30), with data quality issues injected on purpose.
- Cleaned the data in a staging layer and loaded a star-schema warehouse in SQL Server.
- Segmented customers with RFM analysis.
- Forecasted monthly revenue with Python (Holt-Winters).
- Presented the results in a Power BI dashboard.

## Tech stack

SQL Server (T-SQL), Python (pandas, statsmodels, matplotlib), Power BI.

## Architecture

`CustomerInsightsDB` has three schemas:

- `raw`: generated source data with injected quality issues.
- `stg`: cleaned and typed data with quality flags.
- `dw`: star schema (`dim_date`, `dim_customer`, `dim_product`, `fact_orders`), a quarantine table, views, and RFM output.

## Data quality handling

| Issue | Count | Treatment |
|---|---|---|
| Invalid or future order dates | 399 | Moved to `dw.quarantine_orders` |
| Unknown customers | 5,340 | Mapped to the Unknown member (`customer_key = -1`) |
| Negative quantities | 2,006 | Corrected and flagged |
| Invalid discounts | 998 | Reset to 0 and flagged |

Warehouse load: 1,999,601 fact rows, 399 quarantined rows, and zero orphan keys.

## Business rules

- `vw_fact_sales` excludes Cancelled and Returned orders.
- NULL order status is labeled Unknown. Pending and Unknown orders are included.
- `vw_monthly_sales` covers 59 months (2022-01 to 2026-11).

## RFM segmentation

Customers are scored 1 to 5 on recency, frequency and monetary value, then grouped into six segments: Champions, Loyal Customers, New / Promising, At Risk, Lost / Hibernating, and Needs Attention.

The At Risk segment has about 10.8K customers (~22%) and about 9.3bn in historical revenue (illustrative).

## Revenue forecast

Three models were compared on a Jun-Nov 2026 test window:

| Model | MAPE | MAE |
|---|---|---|
| Holt-Winters (selected) | 1.5% | 18.8M |
| Holt | 1.9% | 24.0M |
| Naive | 4.7% | 60.2M |

Forecast for Dec 2026 to May 2027: 1.346B, 1.369B, 1.340B, 1.407B, 1.415B, 1.453B.

**Limitations:** The bands on the forecast chart are approximate residual-based ranges, not 95% confidence intervals. With only 59 months of history, the seasonal pattern is uncertain.

## Dashboard

Dashboard PDF export: `Dashboard/CustomerInsights_Dashboard.pdf`.

## DAX Measures

The Power BI dashboard uses four core DAX measures on the `dw.vw_fact_sales` view: Total Revenue, Total Profit, Total Orders and Profit Margin %. Formulas and explanations are in [DAX/measures.md](DAX/measures.md).

**Overview**
![Overview](Images/overview.jpeg)

**Customers**
![Customers](Images/customer.jpeg)

**Forecast**
![Forecast](Images/forecast.jpeg)

**Data Notes**
![Data Notes](Images/data_notes.jpeg)

## Repository structure

```
CustomerInsights/
├── Dashboard/   PDF export of the dashboard
├── Data/        monthly_sales.csv, revenue_forecast.csv
├── Images/      dashboard screenshots and forecast charts
├── Notebooks/   Python scripts (check_csv.py, explore_sales.py, forecast_revenue.py)
├── SQL/         01 to 12 scripts, run in order
├── DAX/         Power BI DAX measures
└── README.md
```

## How to reproduce

1. Run the scripts in `SQL/` in numeric order (01 to 12) on SQL Server. Script 12 checks the results against the expected counts.
2. Export `dw.vw_monthly_sales` to `Data/monthly_sales.csv`.
3. Run `Notebooks/forecast_revenue.py` to generate `Data/revenue_forecast.csv`.
