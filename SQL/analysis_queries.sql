-- ============================================================================
-- Step 3: Analytical SQL Queries (PostgreSQL)
-- Database: ecommerce_analytics
-- Techniques: JOINs, CTEs, Subqueries, Aggregations, Window Functions
-- Business Rules:
--   * Sales & Profit KPIs include OrderStatus = 'Delivered' and IsReturned = 0.
--   * ShippingFee & TaxAmount are excluded from product Gross Sales.
--   * Return & Payment analyses inspect all orders (Delivered, Returned, Cancelled).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1. Executive Overview: Monthly Revenue, Profit, Orders & MoM Growth %
-- Techniques: CTE, JOINs, Aggregations, LAG() Window Function, Running Total
-- ----------------------------------------------------------------------------
WITH monthly_metrics AS (
    SELECT
        DATE_TRUNC('month', o.orderdate)::DATE AS month_start,
        TO_CHAR(o.orderdate, 'YYYY-MM')        AS year_month,
        COUNT(DISTINCT o.orderid)              AS total_orders,
        SUM(oi.quantity)                       AS units_sold,
        ROUND(SUM(oi.linerevenue), 2)          AS gross_sales,
        ROUND(SUM(oi.quantity * p.unitcost), 2) AS cogs,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit
    FROM orders o
    JOIN orderitems oi ON oi.orderid = o.orderid
    JOIN products p    ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY 1, 2
)
SELECT
    year_month,
    total_orders,
    units_sold,
    gross_sales,
    gross_profit,
    ROUND(gross_profit / NULLIF(gross_sales, 0) * 100, 2) AS gross_margin_pct,
    ROUND(gross_sales / NULLIF(total_orders, 0), 2)       AS avg_order_value,
    LAG(gross_sales) OVER (ORDER BY month_start)          AS prev_month_sales,
    ROUND(
        (gross_sales - LAG(gross_sales) OVER (ORDER BY month_start))
        / NULLIF(LAG(gross_sales) OVER (ORDER BY month_start), 0) * 100,
        2
    ) AS mom_growth_pct,
    SUM(gross_sales) OVER (ORDER BY month_start)          AS ytd_cumulative_sales
FROM monthly_metrics
ORDER BY month_start;

-- ----------------------------------------------------------------------------
-- Q2. Executive Overview: Sales Channel Performance & Share of Revenue
-- Techniques: JOINs, Aggregation, Window Function SUM() OVER()
-- ----------------------------------------------------------------------------
WITH channel_sales AS (
    SELECT
        o.saleschannel,
        COUNT(DISTINCT o.orderid)              AS delivered_orders,
        COUNT(DISTINCT o.customerid)           AS active_customers,
        ROUND(SUM(oi.linerevenue), 2)          AS gross_sales,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit
    FROM orders o
    JOIN orderitems oi ON oi.orderid = o.orderid
    JOIN products p    ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY o.saleschannel
)
SELECT
    saleschannel,
    delivered_orders,
    active_customers,
    gross_sales,
    gross_profit,
    ROUND(gross_profit / NULLIF(gross_sales, 0) * 100, 2) AS gross_margin_pct,
    ROUND(gross_sales / NULLIF(delivered_orders, 0), 2)   AS avg_order_value,
    ROUND(gross_sales / NULLIF(SUM(gross_sales) OVER (), 0) * 100, 2) AS revenue_share_pct
FROM channel_sales
ORDER BY gross_sales DESC;

-- ----------------------------------------------------------------------------
-- Q3. Product Analysis: Category Performance & Discount Impact
-- Techniques: CTE, JOINs, Aggregations, Window Share
-- ----------------------------------------------------------------------------
WITH category_perf AS (
    SELECT
        p.category,
        COUNT(DISTINCT p.productid)                   AS product_count,
        COUNT(DISTINCT o.orderid)                     AS orders_with_category,
        SUM(oi.quantity)                              AS units_sold,
        ROUND(SUM(oi.quantity * oi.unitprice), 2)     AS pre_discount_sales,
        ROUND(SUM(oi.discountamount), 2)              AS total_discount,
        ROUND(SUM(oi.linerevenue), 2)                 AS gross_sales,
        ROUND(SUM(oi.quantity * p.unitcost), 2)       AS cogs,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit
    FROM orderitems oi
    JOIN orders o   ON o.orderid = oi.orderid
    JOIN products p ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY p.category
)
SELECT
    category,
    product_count,
    units_sold,
    pre_discount_sales,
    total_discount,
    ROUND(total_discount / NULLIF(pre_discount_sales, 0) * 100, 2) AS discount_rate_pct,
    gross_sales,
    gross_profit,
    ROUND(gross_profit / NULLIF(gross_sales, 0) * 100, 2)          AS gross_margin_pct,
    ROUND(gross_sales / NULLIF(SUM(gross_sales) OVER (), 0) * 100, 2) AS revenue_share_pct
FROM category_perf
ORDER BY gross_sales DESC;

-- ----------------------------------------------------------------------------
-- Q4. Product Analysis: Top 10 Products by Revenue + Within-Category Rank
-- Techniques: CTE, Window Functions (DENSE_RANK, SUM() OVER)
-- ----------------------------------------------------------------------------
WITH product_metrics AS (
    SELECT
        p.productid,
        p.productname,
        p.category,
        p.brand,
        SUM(oi.quantity)                                           AS units_sold,
        ROUND(SUM(oi.discountamount), 2)                           AS total_discount,
        ROUND(SUM(oi.linerevenue), 2)                              AS gross_sales,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit
    FROM orderitems oi
    JOIN orders o   ON o.orderid = oi.orderid
    JOIN products p ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY p.productid, p.productname, p.category, p.brand
),
ranked_products AS (
    SELECT
        *,
        ROUND(gross_profit / NULLIF(gross_sales, 0) * 100, 2)                 AS gross_margin_pct,
        DENSE_RANK() OVER (ORDER BY gross_sales DESC)                         AS overall_rank,
        DENSE_RANK() OVER (PARTITION BY category ORDER BY gross_sales DESC)   AS category_rank,
        ROUND(gross_sales / NULLIF(SUM(gross_sales) OVER (), 0) * 100, 2)     AS revenue_share_pct
    FROM product_metrics
)
SELECT
    overall_rank,
    productid,
    productname,
    category,
    brand,
    category_rank,
    units_sold,
    total_discount,
    gross_sales,
    gross_profit,
    gross_margin_pct,
    revenue_share_pct
FROM ranked_products
WHERE overall_rank <= 10
ORDER BY overall_rank;

-- ----------------------------------------------------------------------------
-- Q5. Product Analysis: Above-Average Margin Products (Subquery)
-- Techniques: Scalar Subquery, CTE, JOINs
-- ----------------------------------------------------------------------------
WITH product_margins AS (
    SELECT
        p.productid,
        p.productname,
        p.category,
        ROUND(SUM(oi.linerevenue), 2)                              AS gross_sales,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit,
        ROUND(
            SUM(oi.linerevenue - (oi.quantity * p.unitcost))
            / NULLIF(SUM(oi.linerevenue), 0) * 100,
            2
        ) AS gross_margin_pct
    FROM orderitems oi
    JOIN orders o   ON o.orderid = oi.orderid
    JOIN products p ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY p.productid, p.productname, p.category
)
SELECT
    productid,
    productname,
    category,
    gross_sales,
    gross_profit,
    gross_margin_pct
FROM product_margins
WHERE gross_margin_pct > (SELECT AVG(gross_margin_pct) FROM product_margins)
ORDER BY gross_margin_pct DESC;

-- ----------------------------------------------------------------------------
-- Q6. Customer Analysis: Segment Performance & Customer Behaviour
-- Techniques: Multi-CTE, JOINs, Aggregations
-- ----------------------------------------------------------------------------
WITH customer_orders AS (
    SELECT
        c.customerid,
        c.segment,
        COUNT(DISTINCT o.orderid)              AS delivered_orders,
        ROUND(SUM(oi.linerevenue), 2)          AS customer_revenue,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS customer_profit
    FROM customers c
    JOIN orders o      ON o.customerid = c.customerid
    JOIN orderitems oi ON oi.orderid = o.orderid
    JOIN products p    ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY c.customerid, c.segment
),
segment_totals AS (
    SELECT
        c.segment,
        COUNT(DISTINCT c.customerid) AS total_registered_customers
    FROM customers c
    GROUP BY c.segment
)
SELECT
    st.segment,
    st.total_registered_customers,
    COUNT(co.customerid)                                       AS active_customers,
    SUM(CASE WHEN co.delivered_orders >= 2 THEN 1 ELSE 0 END)  AS repeat_customers,
    ROUND(
        SUM(CASE WHEN co.delivered_orders >= 2 THEN 1 ELSE 0 END)::NUMERIC
        / NULLIF(COUNT(co.customerid), 0) * 100,
        2
    ) AS repeat_rate_pct,
    SUM(co.delivered_orders)                                   AS total_orders,
    ROUND(SUM(co.delivered_orders)::NUMERIC / NULLIF(COUNT(co.customerid), 0), 2) AS avg_orders_per_customer,
    ROUND(SUM(co.customer_revenue), 2)                         AS gross_sales,
    ROUND(SUM(co.customer_profit), 2)                          AS gross_profit,
    ROUND(SUM(co.customer_revenue) / NULLIF(COUNT(co.customerid), 0), 2) AS revenue_per_active_customer,
    ROUND(SUM(co.customer_revenue) / NULLIF(SUM(SUM(co.customer_revenue)) OVER (), 0) * 100, 2) AS revenue_share_pct
FROM segment_totals st
LEFT JOIN customer_orders co ON co.segment = st.segment
GROUP BY st.segment, st.total_registered_customers
ORDER BY gross_sales DESC;

-- ----------------------------------------------------------------------------
-- Q7. Customer Analysis: Top 10 Customers & Cumulative Contribution (Pareto)
-- Techniques: CTE, Window Functions (RANK, SUM() OVER)
-- ----------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customerid,
        c.customername,
        c.segment,
        c.state,
        c.region,
        COUNT(DISTINCT o.orderid)     AS delivered_orders,
        SUM(oi.quantity)              AS units_purchased,
        ROUND(SUM(oi.linerevenue), 2) AS gross_sales,
        ROUND(SUM(oi.linerevenue - (oi.quantity * p.unitcost)), 2) AS gross_profit
    FROM customers c
    JOIN orders o      ON o.customerid = c.customerid
    JOIN orderitems oi ON oi.orderid = o.orderid
    JOIN products p    ON p.productid = oi.productid
    WHERE o.orderstatus = 'Delivered'
      AND oi.isreturned = 0
    GROUP BY c.customerid, c.customername, c.segment, c.state, c.region
),
ranked_customers AS (
    SELECT
        *,
        RANK() OVER (ORDER BY gross_sales DESC) AS customer_rank,
        ROUND(gross_sales / NULLIF(SUM(gross_sales) OVER (), 0) * 100, 2) AS revenue_share_pct,
        ROUND(
            SUM(gross_sales) OVER (ORDER BY gross_sales DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            / NULLIF(SUM(gross_sales) OVER (), 0) * 100,
            2
        ) AS cumulative_revenue_pct
    FROM customer_sales
)
SELECT
    customer_rank,
    customerid,
    customername,
    segment,
    state,
    region,
    delivered_orders,
    units_purchased,
    gross_sales,
    gross_profit,
    revenue_share_pct,
    cumulative_revenue_pct
FROM ranked_customers
WHERE customer_rank <= 10
ORDER BY customer_rank;

-- ----------------------------------------------------------------------------
-- Q8. Customer Behaviour: Inactive Customers (NOT EXISTS Subquery)
-- Techniques: Correlated Subquery (NOT EXISTS)
-- ----------------------------------------------------------------------------
SELECT
    c.customerid,
    c.customername,
    c.segment,
    c.city,
    c.state,
    c.signupdate,
    COUNT(o.orderid) AS total_non_delivered_orders
FROM customers c
LEFT JOIN orders o ON o.customerid = c.customerid
WHERE NOT EXISTS (
    SELECT 1
    FROM orders d
    WHERE d.customerid = c.customerid
      AND d.orderstatus = 'Delivered'
)
GROUP BY c.customerid, c.customername, c.segment, c.city, c.state, c.signupdate
ORDER BY c.customerid;

-- ----------------------------------------------------------------------------
-- Q9. Regional Analysis: Region & State Profitability + Return Rate
-- Techniques: Multi-CTE, Conditional Aggregation, JOINs
-- ----------------------------------------------------------------------------
WITH state_sales AS (
    SELECT
        c.region,
        c.state,
        COUNT(DISTINCT CASE WHEN o.orderstatus = 'Delivered' AND oi.isreturned = 0 THEN o.orderid END) AS delivered_orders,
        ROUND(SUM(CASE WHEN o.orderstatus = 'Delivered' AND oi.isreturned = 0 THEN oi.linerevenue ELSE 0 END), 2) AS gross_sales,
        ROUND(SUM(CASE WHEN o.orderstatus = 'Delivered' AND oi.isreturned = 0 THEN oi.linerevenue - (oi.quantity * p.unitcost) ELSE 0 END), 2) AS gross_profit
    FROM customers c
    JOIN orders o      ON o.customerid = c.customerid
    JOIN orderitems oi ON oi.orderid = o.orderid
    JOIN products p    ON p.productid = oi.productid
    GROUP BY c.region, c.state
),
state_orders AS (
    SELECT
        c.region,
        c.state,
        COUNT(DISTINCT o.orderid) AS all_orders,
        COUNT(DISTINCT CASE WHEN o.orderstatus = 'Returned' THEN o.orderid END) AS returned_orders,
        COUNT(DISTINCT CASE WHEN o.orderstatus = 'Cancelled' THEN o.orderid END) AS cancelled_orders
    FROM customers c
    JOIN orders o ON o.customerid = c.customerid
    GROUP BY c.region, c.state
)
SELECT
    ss.region,
    ss.state,
    so.all_orders,
    ss.delivered_orders,
    so.returned_orders,
    ROUND(so.returned_orders::NUMERIC / NULLIF(so.all_orders, 0) * 100, 2) AS return_rate_pct,
    so.cancelled_orders,
    ss.gross_sales,
    ss.gross_profit,
    ROUND(ss.gross_profit / NULLIF(ss.gross_sales, 0) * 100, 2) AS gross_margin_pct,
    RANK() OVER (ORDER BY ss.gross_sales DESC) AS state_sales_rank
FROM state_sales ss
JOIN state_orders so ON so.region = ss.region AND so.state = ss.state
ORDER BY ss.gross_sales DESC;

-- ----------------------------------------------------------------------------
-- Q10. Regional & Operations: Payment Method & Collection Status Breakdown
-- Techniques: JOINs, Conditional Aggregation, Window Share
-- ----------------------------------------------------------------------------
SELECT
    pay.paymentmethod,
    pay.paymentstatus,
    COUNT(*)                                       AS payment_rows,
    ROUND(SUM(o.ordertotal), 2)                    AS total_billed_ordertotal,
    ROUND(SUM(pay.amountpaid), 2)                  AS total_amount_paid,
    ROUND(SUM(
        CASE WHEN pay.paymentstatus = 'Pending'
             THEN o.ordertotal - pay.amountpaid
             ELSE 0
        END
    ), 2)                                          AS pending_receivable_amount,
    ROUND(COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 2) AS share_of_payments_pct
FROM payments pay
JOIN orders o ON o.orderid = pay.orderid
GROUP BY pay.paymentmethod, pay.paymentstatus
ORDER BY pay.paymentmethod, payment_rows DESC;
