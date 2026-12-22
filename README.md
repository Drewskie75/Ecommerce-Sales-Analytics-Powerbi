# E-Commerce Sales Analytics (PostgreSQL & Power BI)

An end-to-end Business Intelligence and Data Analytics portfolio project analyzing 2025 e-commerce transactions across India. The solution integrates a normalized **PostgreSQL** relational database, analytical **SQL** (CTEs, window functions, subqueries, aggregations), **Power Query** ETL transformations, a **star-schema-style Power BI data model**, and **DAX** measures validated against SQL ground truth.

---

## Business Objectives & Questions

1. **Executive Performance:** How are revenue, gross profit, gross margin %, order volume, and average order value (AOV) trending month-over-month across sales channels?
2. **Product & Discount Strategy:** Which categories and top 10 products drive revenue and profit, and how do discount rates affect product margins?
3. **Customer Insights:** How do Consumer, Corporate, and Small Business segments contribute to revenue, and what are active and repeat-purchase rates?
4. **Regional & Operational Health:** Which states and regions lead profitability, what is the order return/cancellation rate, and how much revenue remains pending collection across payment methods?

---

## Architecture & Tech Stack

```text
Raw CSVs (Dataset/)
   │
   ▼
PostgreSQL (ecommerce_analytics) ──▶ SQL Validation & Analytical Queries (SQL/)
   │
   ▼ (Import Mode)
Power Query (Cleaning & PascalCase Standardization)
   │
   ▼
Power BI Star-Schema Model + Date Table + DAX (_Measures)
   │
   ▼
4-Page Interactive Corporate Dashboard (PowerBI/ & Screenshots/)
```

- **Database:** PostgreSQL, pgAdmin 4
- **Querying:** SQL (`JOIN`s, `CTE`s, subqueries, `LAG`, `RANK`, `DENSE_RANK`, `SUM() OVER`)
- **BI & Visualization:** Power BI Desktop, Power Query (M), DAX
- **Version Control:** Git, GitHub

---

## Repository Structure

```text
├── Dataset/
│   ├── Customers.csv        # 600 customers (2022–2025 signups, 5 regions, 3 segments)
│   ├── Products.csv         # 40 SKUs across 5 categories & multiple brands
│   ├── Orders.csv           # 3,200 orders in 2025 (Delivered, Returned, Cancelled)
│   ├── OrderItems.csv       # 6,038 order line items with pricing, discounts & return flags
│   └── Payments.csv         # 3,200 payment records (Paid, Pending, Refunded, Failed)
├── SQL/
│   ├── 00_create_database.sql    # Creates ecommerce_analytics database
│   ├── schema.sql                # 5 relational tables, PK/FK/CHECK constraints & indexes
│   ├── 02_validation_queries.sql # Row counts, FK checks, arithmetic & KPI reconciliation
│   └── analysis_queries.sql      # 10 analytical queries mapped to dashboard pages
├── PowerBI/
│   ├── Build_Guide.md            # Step-by-step PostgreSQL, Power Query, Model & UX guide
│   ├── DAX_Measures.dax          # Date table + complete validated DAX measure library
│   └── ECommerce_Sales_Analytics.pbix # Completed 4-page Power BI Desktop report
├── Screenshots/
│   ├── 01_Executive_Overview.png
│   ├── 02_Product_Analysis.png
│   ├── 03_Customer_Analysis.png
│   ├── 04_Regional_Analysis.png
│   └── README.md
├── .gitignore
└── README.md
```

---

## Verified Dataset Baseline & Business Logic

### Key Assumptions & Business Rules
- **Revenue Scope (`Gross Sales` / `Total Revenue`):** Sum of `OrderItems[LineRevenue]` for orders where `OrderStatus = 'Delivered'` and `IsReturned = 0`. Shipping fees and taxes are tracked separately (`Shipping Revenue`, `Tax Collected`, `Billed Order Total`) and excluded from product revenue.
- **Cost & Profitability:** `Cost of Goods Sold` uses `Quantity * Products[UnitCost]`; `Gross Profit = Gross Sales - COGS`; `Gross Margin % = Gross Profit / Gross Sales`.
- **Operational Integrity:** `Returned` (`180` orders) and `Cancelled` (`99` orders) remain in the model so operational KPIs (`Return Rate %`, `Cancellation Rate %`, `Refunded Amount`, `Failed Payment Orders`) calculate accurately.
- **Payment Grain:** `Payments` is 1:1 with `Orders` (`3,200` rows). All `119` `Pending` payments correspond to `Delivered` orders with `AmountPaid = 0`.
- **Synthetic Data Note:** All records are synthetic portfolio data for 2025 (`2025-01-01` to `2025-12-31`).

### SQL-Verified Baseline Metrics

| KPI | Verified Value |
| :--- | :--- |
| **Gross Sales (Total Revenue)** | `₹ 31,798,896.82` |
| **Cost of Goods Sold (COGS)** | `₹ 21,095,035.22` |
| **Gross Profit** | `₹ 10,703,861.60` |
| **Gross Margin %** | `33.66%` |
| **Delivered Orders** | `2,921` (out of `3,200` total orders) |
| **Units Sold** | `7,284` |
| **Average Order Value (AOV)** | `₹ 10,886.30` |
| **Active Customers** | `595` / `600` (`575` repeat delivered customers) |
| **Return Rate %** | `5.63%` (`180` returned orders) |
| **Cancellation Rate %** | `3.09%` (`99` cancelled orders) |
| **Collected Payments (`Paid`)** | `₹ 31,900,426.49` (`95.54%` collection rate) |
| **Pending Payments** | `₹ 1,490,130.52` (`119` orders) |

---

## Setup & Installation

### 1. Set Up PostgreSQL Database
1. Open **pgAdmin 4** (or `psql`) connected to your local PostgreSQL server.
2. Run [`SQL/00_create_database.sql`](SQL/00_create_database.sql) to create `ecommerce_analytics`.
3. Connect to `ecommerce_analytics` and run [`SQL/schema.sql`](SQL/schema.sql) to create the 5 tables, constraints, and indexes.
4. Import CSVs from `Dataset/` in parent-before-child order (`customers`, `products`, `orders`, `orderitems`, `payments`) via pgAdmin **Import/Export Data** or `\copy` commands in [`SQL/02_validation_queries.sql`](SQL/02_validation_queries.sql).
5. Run [`SQL/02_validation_queries.sql`](SQL/02_validation_queries.sql) to confirm row counts (`600`, `40`, `3,200`, `6,038`, `3,200`), zero orphan foreign keys, and exact KPI totals.
6. Explore [`SQL/analysis_queries.sql`](SQL/analysis_queries.sql) for business insights.

### 2. Build the Power BI Report
1. Open **Power BI Desktop** -> **Get Data -> PostgreSQL database** (`localhost`, database `ecommerce_analytics`, **Import** mode).
2. Follow [`PowerBI/Build_Guide.md`](PowerBI/Build_Guide.md) to rename lowercase PostgreSQL tables/columns to PascalCase, enforce data types, and configure the star-schema relationships.
3. Add the `Date` table and all measures from [`PowerBI/DAX_Measures.dax`](PowerBI/DAX_Measures.dax).
4. Build the 4 report pages (**Executive Overview**, **Product Analysis**, **Customer Analysis**, **Regional & Operations Analysis**) and validate KPIs against the baseline table above.
5. Save your `.pbix` file in `PowerBI/` and export screenshots to `Screenshots/`.

---

## Dashboard Preview

### 1. Executive Overview
![Executive Overview](Screenshots/01_Executive_Overview.png)

### 2. Product Analysis
![Product Analysis](Screenshots/02_Product_Analysis.png)

### 3. Customer Analysis
![Customer Analysis](Screenshots/03_Customer_Analysis.png)

### 4. Regional & Operations Analysis
![Regional Analysis](Screenshots/04_Regional_Analysis.png)

---

## Future Improvements
- Automate ETL ingestion with Python or dbt staging models before Power BI import.
- Add RFM (Recency, Frequency, Monetary) customer scoring in SQL/DAX.
- Configure scheduled dataset refresh via Power BI Service + On-Premises Data Gateway.
