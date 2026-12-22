-- ============================================================================
-- Step 1: PostgreSQL Relational Schema for E-Commerce Sales Analytics
-- Target database: ecommerce_analytics
-- ============================================================================

-- Drop tables in reverse dependency order for clean re-runs
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS orderitems;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

-- 1. Dimension: Customers (600 rows)
CREATE TABLE customers (
    customerid   VARCHAR(10)  PRIMARY KEY,
    customername VARCHAR(100) NOT NULL,
    segment      VARCHAR(30)  NOT NULL,
    city         VARCHAR(60)  NOT NULL,
    state        VARCHAR(60)  NOT NULL,
    region       VARCHAR(30)  NOT NULL,
    signupdate   DATE         NOT NULL
);

-- 2. Dimension: Products (40 rows)
CREATE TABLE products (
    productid   VARCHAR(10)    PRIMARY KEY,
    productname VARCHAR(100)   NOT NULL,
    category    VARCHAR(50)    NOT NULL,
    brand       VARCHAR(50)    NOT NULL,
    listprice   NUMERIC(12, 2) NOT NULL CHECK (listprice >= 0),
    unitcost    NUMERIC(12, 2) NOT NULL CHECK (unitcost >= 0)
);

-- 3. Fact Header: Orders (3,200 rows)
CREATE TABLE orders (
    orderid      VARCHAR(10)    PRIMARY KEY,
    orderdate    DATE           NOT NULL,
    customerid   VARCHAR(10)    NOT NULL REFERENCES customers(customerid),
    orderstatus  VARCHAR(20)    NOT NULL CHECK (orderstatus IN ('Delivered', 'Returned', 'Cancelled')),
    saleschannel VARCHAR(30)    NOT NULL,
    shippingfee  NUMERIC(12, 2) NOT NULL CHECK (shippingfee >= 0),
    taxamount    NUMERIC(12, 2) NOT NULL CHECK (taxamount >= 0),
    ordertotal   NUMERIC(12, 2) NOT NULL CHECK (ordertotal >= 0)
);

-- 4. Fact Line Items: OrderItems (6,038 rows)
CREATE TABLE orderitems (
    orderitemid    VARCHAR(12)    PRIMARY KEY,
    orderid        VARCHAR(10)    NOT NULL REFERENCES orders(orderid),
    productid      VARCHAR(10)    NOT NULL REFERENCES products(productid),
    quantity       INT            NOT NULL CHECK (quantity > 0),
    unitprice      NUMERIC(12, 2) NOT NULL CHECK (unitprice >= 0),
    discountamount NUMERIC(12, 2) NOT NULL CHECK (discountamount >= 0),
    linerevenue    NUMERIC(12, 2) NOT NULL CHECK (linerevenue >= 0),
    isreturned     INT            NOT NULL CHECK (isreturned IN (0, 1))
);

-- 5. Fact Payments: Payments (3,200 rows)
CREATE TABLE payments (
    paymentid     VARCHAR(12)    PRIMARY KEY,
    orderid       VARCHAR(10)    NOT NULL REFERENCES orders(orderid),
    paymentmethod VARCHAR(30)    NOT NULL,
    paymentstatus VARCHAR(20)    NOT NULL CHECK (paymentstatus IN ('Paid', 'Pending', 'Refunded', 'Failed')),
    amountpaid    NUMERIC(12, 2) NOT NULL CHECK (amountpaid >= 0)
);

-- Analytical indexes on foreign keys and common filter/join columns
CREATE INDEX idx_orders_orderdate    ON orders(orderdate);
CREATE INDEX idx_orders_customerid   ON orders(customerid);
CREATE INDEX idx_orders_status       ON orders(orderstatus);
CREATE INDEX idx_orderitems_orderid  ON orderitems(orderid);
CREATE INDEX idx_orderitems_product  ON orderitems(productid);
CREATE INDEX idx_payments_orderid    ON payments(orderid);
CREATE INDEX idx_payments_status     ON payments(paymentstatus);
