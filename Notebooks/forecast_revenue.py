from pathlib import Path
import warnings
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from statsmodels.tsa.holtwinters import ExponentialSmoothing

warnings.filterwarnings("ignore")

base = Path(__file__).resolve().parent.parent
cols = ["year_month", "year", "month_no", "orders", "units", "revenue",
        "cost", "profit", "margin_pct", "active_customers"]
df = pd.read_csv(base / "data" / "monthly_sales.csv", header=None, names=cols)
s = pd.Series(df["revenue"].values, index=pd.to_datetime(df["year_month"] + "-01"))
s = s.asfreq("MS")

H = 6
train, test = s[:-H], s[-H:]

specs = {
    "Holt (trend)": dict(trend="add"),
    "Holt-Winters (trend+season)": dict(trend="add", seasonal="add", seasonal_periods=12),
}

def mape(a, f):
    return float(np.mean(np.abs((a - f) / a)) * 100)

def mae(a, f):
    return float(np.mean(np.abs(a - f)))

forecasts = {"Naive (last value)": pd.Series(train.iloc[-1], index=test.index)}
for name, kw in specs.items():
    forecasts[name] = ExponentialSmoothing(train, **kw).fit().forecast(H)

rows = []
for name, f in forecasts.items():
    rows.append({"model": name, "MAPE_%": round(mape(test, f), 2), "MAE_M": round(mae(test, f) / 1e6, 1)})
res = pd.DataFrame(rows).sort_values("MAPE_%")
print(res.to_string(index=False))

best = min(specs, key=lambda n: mape(test, forecasts[n]))
print("Best model:", best)

final = ExponentialSmoothing(s, **specs[best]).fit()
fc = final.forecast(H)
sd = float(final.resid.std())
out = pd.DataFrame({"month": fc.index.strftime("%Y-%m"), "forecast_revenue": fc.values.round(0),
                    "lower_approx": (fc.values - 1.96 * sd).round(0),
                    "upper_approx": (fc.values + 1.96 * sd).round(0)})
out.to_csv(base / "data" / "revenue_forecast.csv", index=False)
print(out.to_string(index=False))

(base / "images").mkdir(exist_ok=True)
plt.figure(figsize=(10, 5))
plt.plot(s.index, s / 1e9, label="Actual", color="#1f77b4")
plt.plot(test.index, forecasts[best] / 1e9, "--", label="Test forecast", color="orange")
plt.plot(fc.index, fc / 1e9, "-o", label="Next 6 months", color="red")
plt.fill_between(fc.index, (fc - 1.96 * sd) / 1e9, (fc + 1.96 * sd) / 1e9, alpha=0.2, color="red")
plt.title("Revenue Forecast (synthetic data)")
plt.ylabel("Revenue (billions)")
plt.legend()
plt.tight_layout()
plt.savefig(base / "images" / "revenue_forecast.png", dpi=150)
print("Saved forecast files")
