-- ============================================================================
-- Step 2: CSV Import (psql) & Data Integrity Validation Queries
-- Target database: ecommerce_analytics
-- ============================================================================

/*
-- Option A: Import via psql CLI (run from repository root, using client-side \copy)
\copy customers  FROM 'Dataset/Customers.csv'  WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy products   FROM 'Dataset/Products.csv'   WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy orders     FROM 'Dataset/Orders.csv'     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy orderitems FROM 'Dataset/OrderItems.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy payments   FROM 'Dataset/Payments.csv'   WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- Option B: Import via pgAdmin 4 GUI
-- Right-click each table in order:
--   1. customers  -> Import/Export Data -> Format: csv, Header: ON
--   2. products   -> Import/Export Data -> Format: csv, Header: ON
--   3. orders     -> Import/Export Data -> Format: csv, Header: ON
--   4. orderitems -> Import/Export Data -> Format: csv, Header: ON
--   5. payments   -> Import/Export Data -> Format: csv, Header: ON
-- (Import parents before children so Foreign Key constraints succeed.)
*/

-- ----------------------------------------------------------------------------
-- 1. Row Count Validation
-- Expected: customers=600, products=40, orders=3200, orderitems=6038, payments=3200
-- ----------------------------------------------------------------------------
SELECT 'customers'  AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'products'   AS table_name, COUNT(*) AS row_count FROM products
UNION ALL
SELECT 'orders'     AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL
SELECT 'orderitems' AS table_name, COUNT(*) AS row_count FROM orderitems
UNION ALL
SELECT 'payments'   AS table_name, COUNT(*) AS row_count FROM payments;

-- ----------------------------------------------------------------------------
-- 2. Foreign Key & Orphan Record Checks (Expected: all 0)
-- ----------------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM orders o
     LEFT JOIN customers c ON c.customerid = o.customerid
     WHERE c.customerid IS NULL) AS orphan_orders_customer,
    (SELECT COUNT(*) FROM orderitems oi
     LEFT JOIN orders o ON o.orderid = oi.orderid
     WHERE o.orderid IS NULL) AS orphan_orderitems_order,
    (SELECT COUNT(*) FROM orderitems oi
     LEFT JOIN products p ON p.productid = oi.productid
     WHERE p.productid IS NULL) AS orphan_orderitems_product,
    (SELECT COUNT(*) FROM payments pay
     LEFT JOIN orders o ON o.orderid = pay.orderid
     WHERE o.orderid IS NULL) AS orphan_payments_order;

-- ----------------------------------------------------------------------------
-- 3. LineRevenue & OrderTotal Arithmetic Reconciliation (Expected: all 0)
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS linerevenue_mismatches
FROM orderitems
WHERE ABS(linerevenue - ROUND(quantity * unitprice - discountamount, 2)) > 0.02;

WITH item_sums AS (
    SELECT orderid, SUM(linerevenue) AS items_revenue
    FROM orderitems
    GROUP BY orderid
)
SELECT COUNT(*) AS ordertotal_mismatches
FROM orders o
JOIN item_sums i ON i.orderid = o.orderid
WHERE ABS(o.ordertotal - ROUND(i.items_revenue + o.shippingfee + o.taxamount, 2)) > 0.02;

-- ----------------------------------------------------------------------------
-- 4. OrderStatus x IsReturned x PaymentStatus Cross-Check
-- ----------------------------------------------------------------------------
SELECT
    o.orderstatus,
    oi.isreturned,
    COUNT(*) AS line_item_count
FROM orders o
JOIN orderitems oi ON oi.orderid = o.orderid
GROUP BY o.orderstatus, oi.isreturned
ORDER BY o.orderstatus, oi.isreturned;

SELECT
    o.orderstatus,
    pay.paymentstatus,
    COUNT(*) AS order_count,
    ROUND(SUM(o.ordertotal), 2) AS sum_ordertotal,
    ROUND(SUM(pay.amountpaid), 2) AS sum_amountpaid
FROM orders o
JOIN payments pay ON pay.orderid = o.orderid
GROUP BY o.orderstatus, pay.paymentstatus
ORDER BY o.orderstatus, pay.paymentstatus;

-- ----------------------------------------------------------------------------
-- 5. Baseline KPI Reconciliation (Compare directly against Power BI cards!)
-- ----------------------------------------------------------------------------
WITH delivered_items AS (
    SELECT
        oi.orderid,
        o.customerid,
        oi.quantity,
        oi.linerevenue,
        oi.discountamount,
        oi.quantity * p.unitcost AS line_cogs
    FROM orderitems oi
    JOIN orders o   ON o.orderid = oi.orderid
    JOIN products p ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
)
SELECT
    ROUND(SUM(linerevenue), 2)                                     AS gross_sales,
    ROUND(SUM(line_cogs), 2)                                       AS cost_of_goods_sold,
    ROUND(SUM(linerevenue - line_cogs), 2)                         AS gross_profit,
    ROUND(SUM(linerevenue - line_cogs) / NULLIF(SUM(linerevenue), 0) * 100, 2) AS gross_margin_pct,
    COUNT(DISTINCT orderid)                                        AS total_delivered_orders,
    SUM(quantity)                                                  AS units_sold,
    ROUND(SUM(linerevenue) / NULLIF(COUNT(DISTINCT orderid), 0), 2) AS average_order_value,
    COUNT(DISTINCT customerid)                                     AS active_customers
FROM delivered_items;
