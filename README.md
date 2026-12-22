# E-Commerce Sales Analytics

Analysis of 2025 Indian e-commerce transactions (`3,200` orders, `6,038` line items, `600` customers, `40` products) built with **PostgreSQL**, **SQL**, **Power Query**, **DAX**, and **Power BI Desktop**.

The goal of this project is to track revenue, gross margin, discounting impact, customer repeat behavior, order returns, and pending payment receivables from a single normalized relational database.

---

## Dashboard Preview

### Executive Overview
![Executive Overview](Screenshots/01_Executive_Overview.png)

### Product Analysis
![Product Analysis](Screenshots/02_Product_Analysis.png)

### Customer Analysis
![Customer Analysis](Screenshots/03_Customer_Analysis.png)

### Regional & Operations Analysis
![Regional Analysis](Screenshots/04_Regional_Analysis.png)

---

## Key Findings (2025 Dataset)

- **Overall Performance:** Across `2,921` delivered orders (`7,284` units), net product revenue (`Gross Sales`) reached **₹ 31,798,896.82** with **₹ 10,703,861.60** in Gross Profit (**33.66%** gross margin) and an Average Order Value of **₹ 10,886.30**.
- **Category Trade-offs:** **Sports** led total revenue (**₹ 7.63M**, `33.28%` margin), while **Electronics** achieved the highest gross margin (**36.78%** on `₹ 6.46M` revenue). **Home & Kitchen** generated `₹ 6.50M` in sales but had the lowest margin (**27.91%**).
- **Regional Split:** **West** (`₹ 7.67M`) and **South** (`₹ 7.27M`) accounted for nearly half of all revenue, whereas **East** (`₹ 4.47M`) had the lowest volume.
- **Customer Retention:** `595` of `600` registered customers placed at least one delivered order, with `575` (**96.64%**) placing two or more delivered orders.
- **Returns & Receivables:** `180` orders were returned (**5.63%** return rate, `₹ 2,046,588.25` refunded) and `99` were cancelled (**3.09%**). Among delivered orders, `119` still show `Pending` payment status, leaving **₹ 1,490,130.52** uncollected (**95.54%** collection rate).

---

## Data Model & Business Rules

```text
Customers (1) ──< Orders (*) >── (1) Date
                    │
         ┌──────────┴──────────┐
         ▼ (*)                 ▼ (*)
    OrderItems              Payments
         ▲ (*)
         │
    Products (1)
```

- **Revenue Scope:** `Gross Sales` sums `OrderItems[LineRevenue]` where `OrderStatus = "Delivered"` and `IsReturned = 0`. Shipping fees and taxes are tracked separately (`Orders[ShippingFee]`, `Orders[TaxAmount]`) and excluded from product revenue.
- **Profitability:** `Cost of Goods Sold` multiplies `OrderItems[Quantity]` by `Products[UnitCost]` via `RELATED()`. `Gross Profit = Gross Sales - COGS`.
- **Operational Visibility:** `Returned` and `Cancelled` orders are intentionally retained in the model so return rates, cancellation rates, and refunds calculate alongside delivered sales.
- **Payment Grain:** `Payments` has a `1:1` relationship with `Orders` in the source data, modeled as `Orders (1) -> (*) Payments` (single direction). `Pending Payments` uses `SUMX` + `RELATED(Orders[OrderTotal])` so slicing by `PaymentMethod` remains accurate.
- **Source Data:** Synthetic 2025 e-commerce dataset (`2025-01-01` to `2025-12-31`).

---

## Repository Contents

```text
├── Dataset/
│   ├── Customers.csv
│   ├── Products.csv
│   ├── Orders.csv
│   ├── OrderItems.csv
│   └── Payments.csv
├── SQL/
│   ├── 00_create_database.sql     # Creates ecommerce_analytics database
│   ├── schema.sql                 # 5 tables, PK/FK/CHECK constraints, indexes
│   ├── 02_validation_queries.sql  # Row counts, orphan FK checks, KPI reconciliation
│   └── analysis_queries.sql       # 10 analytical queries (CTEs, window functions, subqueries)
├── PowerBI/
│   ├── ECommerce_Sales_Analytics.pbix
│   ├── DAX_Measures.dax           # Date table + all DAX measures
│   └── Build_Guide.md             # Power Query, modeling & report build notes
└── Screenshots/
    ├── 01_Executive_Overview.png
    ├── 02_Product_Analysis.png
    ├── 03_Customer_Analysis.png
    └── 04_Regional_Analysis.png
```

---

## How to Run Locally

1. **PostgreSQL Setup:**
   - Run [`SQL/00_create_database.sql`](SQL/00_create_database.sql) against `postgres`.
   - Connect to `ecommerce_analytics` and run [`SQL/schema.sql`](SQL/schema.sql).
   - Import the 5 CSVs from `Dataset/` in order (`customers`, `products`, `orders`, `orderitems`, `payments`).
   - Run [`SQL/02_validation_queries.sql`](SQL/02_validation_queries.sql) to verify row counts and KPI totals, then explore [`SQL/analysis_queries.sql`](SQL/analysis_queries.sql).

2. **Power BI Desktop:**
   - Open [`PowerBI/ECommerce_Sales_Analytics.pbix`](PowerBI/ECommerce_Sales_Analytics.pbix).
   - If refreshing from your local PostgreSQL instance, go to **Transform data → Data source settings** and update the `localhost` / `ecommerce_analytics` credentials.
