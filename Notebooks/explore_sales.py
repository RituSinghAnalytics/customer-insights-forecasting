from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt

base = Path(__file__).resolve().parent.parent
cols = ["year_month", "year", "month_no", "orders", "units", "revenue",
        "cost", "profit", "margin_pct", "active_customers"]

df = pd.read_csv(base / "data" / "monthly_sales.csv", header=None, names=cols)
df["month"] = pd.to_datetime(df["year_month"] + "-01")

print(df[["year_month", "orders", "revenue", "active_customers"]].head(3))
print(df[["year_month", "orders", "revenue", "active_customers"]].tail(3))
print("Months:", len(df))

(base / "images").mkdir(exist_ok=True)
fig, ax = plt.subplots(2, 1, figsize=(10, 7), sharex=True)
ax[0].plot(df["month"], df["revenue"] / 1e9, marker="o", color="#1f77b4")
ax[0].set_title("Monthly Revenue (synthetic data)")
ax[0].set_ylabel("Revenue (billions)")
ax[1].plot(df["month"], df["active_customers"], marker="o", color="#2ca02c")
ax[1].set_title("Active Customers per Month")
ax[1].set_ylabel("Customers")
plt.tight_layout()
plt.savefig(base / "images" / "revenue_trend.png", dpi=150)
print("Saved chart")
