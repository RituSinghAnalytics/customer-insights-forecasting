from pathlib import Path
import csv

path = Path(__file__).resolve().parent.parent / "data" / "monthly_sales.csv"
print("Looking for:", path)

rows = list(csv.reader(path.open(encoding="utf-8-sig", newline="")))

print("Total lines:", len(rows))
print("Header:", rows[0])
print("First month:", rows[1][0])
print("Last month:", rows[-1][0])
