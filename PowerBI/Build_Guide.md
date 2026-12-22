# Power BI Step-by-Step Build Guide (PostgreSQL + Power Query + Star Schema + DAX)

This guide walks you through building the **E-Commerce Sales Analytics** `.pbix` report in **Power BI Desktop** from PostgreSQL (`ecommerce_analytics`), designed clearly for beginners with SQL experience.

---

## Phase 1: Connect Power BI Desktop to PostgreSQL

1. Open **Power BI Desktop**.
2. Click **Get Data** -> **More...** -> **Database** -> **PostgreSQL database** -> **Connect**.
3. Enter connection details:
   - **Server**: `localhost` (or `localhost:5432` if non-default port)
   - **Database**: `ecommerce_analytics`
   - **Data Connectivity mode**: **Import** (recommended over DirectQuery so all DAX time-intelligence functions such as `DATEADD` and `TOTALYTD` work cleanly).
4. Choose **Database** credentials and enter your PostgreSQL username (`postgres`) and password -> **Connect**.
5. In the Navigator window, select all five tables:
   - `customers`
   - `orders`
   - `orderitems`
   - `payments`
   - `products`
6. Click **Transform Data** (do **not** click Load yet — we must clean and standardize table/column names first).

> **Note (Offline / CSV Fallback):** If connecting from a machine without PostgreSQL, use **Get Data -> Text/CSV** for the 5 files in `Dataset/` and still apply the cleaning rules below.

---

## Phase 2: Power Query Cleaning & Standardization

### Why Rename Tables and Columns?
PostgreSQL automatically folds unquoted SQL table and column names to **lowercase** (`customers`, `customerid`, `linerevenue`). Meanwhile, clean BI models and `PowerBI/DAX_Measures.dax` use readable **PascalCase** names (`Customers`, `CustomerID`, `LineRevenue`). Renaming them in Power Query ensures every DAX measure works without syntax errors and makes report fields presentation-ready.

### Step-by-Step Power Query Checklist

1. **Rename Queries (Tables) in the Queries pane:**
   - `customers` -> `Customers`
   - `products` -> `Products`
   - `orders` -> `Orders`
   - `orderitems` -> `OrderItems`
   - `payments` -> `Payments`

2. **Rename Columns to PascalCase:**
   - `Customers`: `CustomerID`, `CustomerName`, `Segment`, `City`, `State`, `Region`, `SignupDate`
   - `Products`: `ProductID`, `ProductName`, `Category`, `Brand`, `ListPrice`, `UnitCost`
   - `Orders`: `OrderID`, `OrderDate`, `CustomerID`, `OrderStatus`, `SalesChannel`, `ShippingFee`, `TaxAmount`, `OrderTotal`
   - `OrderItems`: `OrderItemID`, `OrderID`, `ProductID`, `Quantity`, `UnitPrice`, `DiscountAmount`, `LineRevenue`, `IsReturned`
   - `Payments`: `PaymentID`, `OrderID`, `PaymentMethod`, `PaymentStatus`, `AmountPaid`

3. **Set Exact Data Types (Transform -> Data Type):**
   - **Dates (`Date`, NOT Date/Time):** `Orders[OrderDate]`, `Customers[SignupDate]`
   - **Fixed Decimal Number / Decimal Number:** `Products[ListPrice]`, `Products[UnitCost]`, `Orders[ShippingFee]`, `Orders[TaxAmount]`, `Orders[OrderTotal]`, `OrderItems[UnitPrice]`, `OrderItems[DiscountAmount]`, `OrderItems[LineRevenue]`, `Payments[AmountPaid]`
   - **Whole Number:** `OrderItems[Quantity]`, `OrderItems[IsReturned]`
   - **Text:** all ID and categorical columns (`CustomerID`, `OrderID`, `ProductID`, `OrderStatus`, etc.)

4. **Trim & Clean Text Columns:**
   - Select text columns -> **Transform -> Format -> Trim** and **Clean** to eliminate trailing whitespace or hidden control characters.

5. **Validate Keys & Preserve Operational Rows:**
   - Verify no `null` / blank values on primary keys (`CustomerID`, `ProductID`, `OrderID`, `OrderItemID`, `PaymentID`).
   - **Do NOT filter out `Returned` or `Cancelled` orders** in Power Query! They are required for Page 4 (`Return Rate %`, `Cancelled Orders`, `Refunded Amount`). Sales KPIs exclude them dynamically via DAX.

6. Click **Home -> Close & Apply**.

---

## Phase 3: Star-Schema-Style Data Modeling & Date Table

### 1. Create the Dedicated `Date` Table
1. Switch to **Model view** or **Table view**.
2. Click **Modeling -> New table** and paste the `Date = CALENDAR(...)` expression from `PowerBI/DAX_Measures.dax`.
3. Add the 6 calculated columns (`Year`, `Month Number`, `Month`, `Quarter`, `Year-Month`, `YearMonthSort`).
4. Set sort orders:
   - Select `Date[Month]` -> **Column tools -> Sort by column -> Month Number**.
   - Select `Date[Year-Month]` -> **Column tools -> Sort by column -> YearMonthSort**.
5. Right-click `Date` -> **Mark as date table** -> choose `Date[Date]`.

### 2. Configure Relationships (Model View)
Verify or create these **single-direction, one-to-many (`1 -> *`)** relationships:

| From (One Side) | To (Many Side) | Cardinality | Cross-Filter Direction |
| :--- | :--- | :--- | :--- |
| `Customers[CustomerID]` | `Orders[CustomerID]` | `1 -> *` | Single (`Customers` filters `Orders`) |
| `Date[Date]` | `Orders[OrderDate]` | `1 -> *` | Single (`Date` filters `Orders`) |
| `Orders[OrderID]` | `OrderItems[OrderID]` | `1 -> *` | Single (`Orders` filters `OrderItems`) |
| `Products[ProductID]` | `OrderItems[ProductID]` | `1 -> *` | Single (`Products` filters `OrderItems`) |
| `Orders[OrderID]` | `Payments[OrderID]` | `1 -> *` | Single (`Orders` filters `Payments`) |

**Critical Modeling Rules:**
- **Never** turn on bi-directional cross-filtering between `Orders` and `Payments` or `Orders` and `OrderItems`.
- **Never** link `Customers` directly to `OrderItems` (keep `Orders` as the header bridge so `Customers` filters `OrderItems` through `Orders` unambiguously).
- Because `Payments` and `OrderItems` are sibling fact tables under `Orders`, **do not** slice `OrderItems`-based measures (`Gross Sales`, `Units Sold`) by `Payments[PaymentMethod]`. Keep Payment visuals paired with Payment-grain measures (`Collected Payments`, `Pending Payments`, `Payment Collection Rate %`, `Pending Payment Orders`).

### 3. Create a `_Measures` Container Table
1. Click **Home -> Enter Data** -> name the table `_Measures` -> **Load**.
2. Create all measures from `PowerBI/DAX_Measures.dax` inside `_Measures` (assign Display Folders like `01 Sales`, `02 Time Intelligence`, `03 Products`, `04 Customers`, `05 Operations & Payments`).
3. Hide the placeholder `Column1` in `_Measures`, and hide foreign keys on fact tables (`Orders[CustomerID]`, `OrderItems[OrderID]`, `OrderItems[ProductID]`, `Payments[OrderID]`) from Report view for a clean field list.

---

## Phase 4: Build the Four Dashboard Pages

### Visual & Theme Guidelines
- **Canvas size:** `16:9` (1280 x 720).
- **Corporate Palette:**
  - Header / Primary Navy: `#0F2942`
  - Revenue Accent (Royal Blue): `#1D6FA5`
  - Profit / Positive Accent (Teal): `#0E9F8E`
  - Warning / Returns / Discount Accent (Coral/Amber): `#D97706` / `#DC2626`
  - Page Background: `#F5F7FA`, Card Background: `#FFFFFF` with subtle border `#E2E8F0`
- **Formatting:**
  - Currency measures (`Gross Sales`, `Gross Profit`, `Average Order Value`, `Total Discount`, `Pending Payments`, etc.): `₹ #,##0` (or `₹ #,##0.00` for AOV).
  - Percentage measures (`Gross Margin %`, `MoM Revenue Growth %`, `Return Rate %`, `Discount Rate %`, `Payment Collection Rate %`): `0.00%` or `0.0%`.
  - Count measures (`Total Orders`, `Units Sold`, `Active Customers`): `#,##0`.
- **Interactive UX:**
  - Sync `Date[Year-Month]` (or `Date[Month]`) and `Customers[Region]` slicers across pages via **View -> Sync slicers**.
  - Add a **Reset Filters** button in the top-right header linked to a Bookmark (with *Data* checked and *Display* unchecked if needed, or capturing default cleared state).
  - Add a **Report Page Tooltip** (`Product Tooltip` or `Customer Tooltip`) showing Margin %, Units Sold, and Discount Rate % on hover.
  - Add a **Drill-Through** page (or drill-through enabled on Page 2/Page 3) so right-clicking a `Category` or `State` lets users inspect underlying products/orders.

---

### Page 1: Executive Overview
- **Top Slicer Bar:** `Date[Year-Month]` (Dropdown/Between), `Customers[Region]`, `Orders[SalesChannel]`
- **KPI Cards (Row 1 - 5 Cards):**
  1. `Total Revenue` (or `Gross Sales`)
  2. `Gross Profit`
  3. `Gross Margin %`
  4. `Total Orders`
  5. `Average Order Value`
- **Visuals (2x2 Grid):**
  1. **Combo Line & Column Chart (Top Left):** *Monthly Sales & MoM Trend* -> X-axis: `Date[Year-Month]`, Column Y-axis: `Gross Sales`, Line Y-axis: `Gross Profit` (or `MoM Revenue Growth %`).
  2. **Clustered Bar Chart (Top Right):** *Category Performance* -> Y-axis: `Products[Category]`, X-axis: `Gross Sales` & `Gross Profit`.
  3. **Donut Chart (Bottom Left):** *Sales Channel Mix* -> Legend: `Orders[SalesChannel]`, Values: `Gross Sales` (or `Total Orders`), Detail labels: Category + % of total.
  4. **Summary Table / Card Strip (Bottom Right):** `SalesChannel` with `Total Orders`, `Gross Sales`, `Gross Profit`, `Gross Margin %`, `Average Order Value`.

---

### Page 2: Product Analysis
- **Top Slicer Bar:** `Products[Category]`, `Products[Brand]`, `Date[Year-Month]`
- **KPI Cards (Row 1 - 4 Cards):**
  1. `Units Sold`
  2. `Gross Sales`
  3. `Gross Profit`
  4. `Total Discount` & `Discount Rate %` (4th & 5th card if 5-card row)
- **Visuals:**
  1. **Clustered Bar Chart (Top Left):** *Top 10 Products by Revenue* -> Y-axis: `Products[ProductName]`, X-axis: `Gross Sales`. Apply **Visual-level Top N filter**: Top `10` by `Gross Sales`.
  2. **Clustered Column Chart (Top Right):** *Category Profitability* -> X-axis: `Products[Category]`, Y-axis: `Gross Profit`, Tooltip: `Gross Margin %`.
  3. **Scatter / Combo Chart (Bottom Left):** *Discount vs. Profitability Analysis* -> Category or ProductName by `Discount Rate %` vs `Gross Margin %` (bubble size: `Units Sold`).
  4. **Hierarchy Matrix (Bottom Right):** Rows: `Products[Category]` -> `Products[ProductName]`; Values: `Units Sold`, `Pre-Discount Sales`, `Total Discount`, `Discount Rate %`, `Gross Sales`, `Gross Profit`, `Gross Margin %`. Enable conditional formatting data bars on `Gross Sales` and background color scale on `Gross Margin %`.

---

### Page 3: Customer Analysis
- **Top Slicer Bar:** `Customers[Segment]`, `Customers[Region]`, `Customers[State]`
- **KPI Cards (Row 1 - 5 Cards):**
  1. `Active Customers` (out of 600)
  2. `Repeat Customers`
  3. `Repeat Customer Rate %`
  4. `Orders per Active Customer`
  5. `Revenue per Active Customer`
- **Visuals:**
  1. **Clustered Bar / Donut Chart (Top Left):** *Revenue Contribution by Segment* -> `Customers[Segment]` with `Gross Sales` and `Customer Revenue Share %`.
  2. **Clustered Bar Chart (Top Right):** *Top 10 Customers by Revenue* -> Y-axis: `Customers[CustomerName]`, X-axis: `Gross Sales` (Top N = 10 filter).
  3. **Clustered Column / Bar Chart (Bottom Left):** *Customer Behaviour by Segment* -> `Customers[Segment]` with `Active Customers`, `Repeat Customer Rate %`, `Average Order Value`.
  4. **Customer Leaderboard Table (Bottom Right):** `Customers[CustomerName]`, `Customers[Segment]`, `Customers[State]`, `Total Orders`, `Gross Sales`, `Customer Revenue Share %`, `Gross Profit`.

---

### Page 4: Regional & Operations Analysis
- **Top Slicer Bar:** `Customers[Region]`, `Orders[SalesChannel]`, `Date[Year-Month]`
- **KPI Cards (Row 1 - 5 Cards):**
  1. `Returned Orders`
  2. `Return Rate %`
  3. `Cancelled Orders` (`Cancellation Rate %` in callout/subtitle)
  4. `Collected Payments` (`Payment Collection Rate %`)
  5. `Pending Payments` (`Pending Payment Orders`)
- **Visuals:**
  1. **Clustered Bar Chart (Top Left):** *State-Wise Sales Performance* -> Y-axis: `Customers[State]`, X-axis: `Gross Sales` (sorted descending).
  2. **Clustered Column Chart (Top Right):** *Region-Wise Profitability* -> X-axis: `Customers[Region]`, Y-axis: `Gross Sales` and `Gross Profit`, Tooltip: `Gross Margin %`.
  3. **Stacked Column / Bar Chart (Bottom Left):** *Payment Analysis by Method & Status* -> X-axis: `Payments[PaymentMethod]`, Legend: `Payments[PaymentStatus]`, Values: `Collected Payments` / `Pending Payments` / `Refunded Amount` (or `COUNT(Payments[PaymentID])` + `Collected Payments` + `Pending Payments` matrix).
  4. **State & Channel Operations Table (Bottom Right):** `Customers[Region]`, `Customers[State]`, `Total Orders`, `Gross Sales`, `Gross Profit`, `Gross Margin %`, `Return Rate %`.

---

## Phase 5: SQL-to-DAX Validation Checklist

Before exporting screenshots or publishing, verify your unfiltered Power BI KPI cards match these exact figures verified against PostgreSQL / raw CSVs:

| Metric | Expected Unfiltered Value |
| :--- | :--- |
| **Gross Sales (Total Revenue)** | `₹ 31,798,896.82` |
| **Cost of Goods Sold (COGS)** | `₹ 21,095,035.22` |
| **Gross Profit** | `₹ 10,703,861.60` |
| **Gross Margin %** | `33.66%` |
| **Total Orders (Delivered)** | `2,921` |
| **Units Sold** | `7,284` |
| **Average Order Value (AOV)** | `₹ 10,886.30` |
| **Total Discount (Delivered, Non-Returned)** | `₹ 2,216,643.05` |
| **Active Customers** | `595` (out of `600`) |
| **Repeat Customers (2+ Delivered Orders)** | `575` (`96.64%`) |
| **Returned Orders / Return Rate %** | `180` / `5.63%` (`180 / 3,200`) |
| **Cancelled Orders / Cancellation Rate %** | `99` / `3.09%` (`99 / 3,200`) |
| **Collected Payments (`Paid`)** | `₹ 31,900,426.49` (`2,802` orders) |
| **Pending Payments** | `₹ 1,490,130.52` (`119` orders) |
| **Payment Collection Rate %** | `95.54%` |
| **Refunded Amount** | `₹ 2,046,588.25` (`180` orders) |

Also verify:
- Filtering to `Region = West` yields `Gross Sales = ₹ 7,668,713.66`, `Gross Profit = ₹ 2,571,732.11` (`33.54%`).
- Filtering to `Category = Sports` yields `Gross Sales = ₹ 7,629,434.25`, `Gross Profit = ₹ 2,538,967.04` (`33.28%`).
- Filtering to `Payments[PaymentMethod] = Debit Card` updates `Pending Payments` cleanly without distorting totals.
