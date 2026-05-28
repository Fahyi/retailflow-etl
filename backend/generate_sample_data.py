"""Generate sample orders.csv with ~500 rows including intentional dirty data."""

import csv
import random
import os

random.seed(42)

# Product prices (transaction price varies around these base prices)
product_prices = {
    "P001": 29.99, "P002": 89.99, "P003": 49.99, "P004": 45.00, "P005": 199.99,
    "P006": 24.99, "P007": 59.99, "P008": 79.99, "P009": 39.99, "P010": 14.99,
    "P011": 24.99, "P012": 34.99, "P013": 19.99, "P014": 42.99, "P015": 39.99,
    "P016": 34.99, "P017": 29.99, "P018": 25.99, "P019": 19.99, "P020": 12.99,
}

product_ids = list(product_prices.keys())
customer_ids = [f"C{str(i).zfill(3)}" for i in range(1, 51)]
statuses = ["completed", "completed", "completed", "completed", "completed",
            "completed", "completed", "shipped", "shipped", "cancelled"]

# Date formats: mostly YYYY-MM-DD, with some variations
MONTH_NAMES = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
               "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

def random_date(year, month):
    day = random.randint(1, 28)
    fmt = random.choices(
        [
            f"{year}-{month:02d}-{day:02d}",                        # YYYY-MM-DD (standard)
            f"{month:02d}/{day:02d}/{year}",                         # MM/DD/YYYY
            f"{MONTH_NAMES[month - 1]} {day}, {year}",              # Mon DD, YYYY
        ],
        weights=[85, 10, 5],
        k=1
    )[0]
    return fmt

rows = []
order_num = 1

# Generate orders across 8 months: Oct 2024 - May 2025
for year, month in [
    (2024, 10), (2024, 11), (2024, 12),
    (2025, 1), (2025, 2), (2025, 3), (2025, 4), (2025, 5),
]:
    # ~60 orders per month, more in Dec/Jan (holiday season)
    count = random.randint(55, 70)
    if month == 12 or month == 1:
        count = random.randint(70, 85)

    for _ in range(count):
        oid = f"ORD-{order_num:04d}"
        cid = random.choice(customer_ids)
        pid = random.choice(product_ids)
        qty = random.randint(1, 5)
        # Add slight price variation (discounts/promotions)
        base_price = product_prices[pid]
        price = round(base_price * random.uniform(0.85, 1.05), 2)
        date = random_date(year, month)
        status = random.choice(statuses)
        rows.append([oid, cid, pid, qty, price, date, status])
        order_num += 1

# --- Intentional dirty data ---

# 1. Add ~10 duplicate order_ids (copy existing rows)
duplicate_indices = random.sample(range(len(rows)), 10)
for idx in duplicate_indices:
    rows.append(list(rows[idx]))  # exact duplicate

# 2. Add ~5 rows with null/empty critical fields
for i in range(5):
    oid = f"ORD-{order_num:04d}"
    order_num += 1
    cid = random.choice(customer_ids)
    pid = random.choice(product_ids)
    qty = random.randint(1, 3)
    price = round(product_prices[pid] * random.uniform(0.9, 1.0), 2)
    date = random_date(2025, 3)
    status = "completed"

    row = [oid, cid, pid, qty, price, date, status]
    # Null out a random critical field
    null_field = random.choice([0, 1, 2, 3, 4])  # order_id, customer_id, product_id, quantity, price
    row[null_field] = ""
    rows.append(row)

# 3. Add ~3 rows with unparseable dates
for i in range(3):
    oid = f"ORD-{order_num:04d}"
    order_num += 1
    rows.append([oid, random.choice(customer_ids), random.choice(product_ids),
                 random.randint(1, 3), 29.99, "not-a-date", "completed"])

# 4. Add ~3 rows referencing non-existent product_ids (will be dropped on join)
for i in range(3):
    oid = f"ORD-{order_num:04d}"
    order_num += 1
    rows.append([oid, random.choice(customer_ids), f"P999",
                 random.randint(1, 2), 15.99, random_date(2025, 4), "completed"])

# 5. Add ~3 rows referencing non-existent customer_ids (will be dropped on join)
for i in range(3):
    oid = f"ORD-{order_num:04d}"
    order_num += 1
    rows.append([oid, "C999", random.choice(product_ids),
                 random.randint(1, 2), 25.99, random_date(2025, 4), "completed"])

# Shuffle to mix dirty data in
random.shuffle(rows)

# Write CSV
output_path = os.path.join(os.path.dirname(__file__), "sample_data", "orders.csv")
os.makedirs(os.path.dirname(output_path), exist_ok=True)

with open(output_path, "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["order_id", "customer_id", "product_id", "quantity", "price", "order_date", "status"])
    writer.writerows(rows)

print(f"Generated {len(rows)} rows → {output_path}")
print(f"  - ~10 duplicate order_ids")
print(f"  - ~5 rows with null critical fields")
print(f"  - ~3 rows with unparseable dates")
print(f"  - ~3 rows referencing non-existent products (P999)")
print(f"  - ~3 rows referencing non-existent customers (C999)")
