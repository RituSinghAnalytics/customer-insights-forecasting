# DAX Measures

Core measures used in the Power BI dashboard. They are built on the `dw.vw_fact_sales` view of the SQL Server warehouse.

## Total Revenue
```DAX
Total Revenue = SUM('dw vw_fact_sales'[revenue])
```
Sum of revenue across all orders in the current filter context.

## Total Profit
```DAX
Total Profit = SUM('dw vw_fact_sales'[profit])
```
Sum of profit across all orders in the current filter context.

## Total Orders
```DAX
Total Orders = DISTINCTCOUNT('dw vw_fact_sales'[order_id])
```
Number of unique orders. DISTINCTCOUNT is used so an order with multiple lines is counted once.

## Profit Margin %
```DAX
Profit Margin % = DIVIDE([Total Profit], [Total Revenue])
```
Profit as a share of revenue. DIVIDE returns blank instead of an error when revenue is zero.

## Notes
- All measures respond to slicers and filters on the dashboard (date, region, product, customer segment).
- Forecast and RFM segments are calculated in Python and loaded into the model, not created in DAX.
