-- ============================================================================
-- Step 0: Create the PostgreSQL database
-- Run this connected to the default 'postgres' database in pgAdmin 4 or psql.
-- ============================================================================

-- Optional: Drop existing database if recreating from scratch (close active connections first)
-- DROP DATABASE IF EXISTS ecommerce_analytics;

CREATE DATABASE ecommerce_analytics
    WITH
    OWNER = postgres
    ENCODING = 'UTF8'
    TEMPLATE = template0;

-- In psql, switch to the new database before running schema.sql:
-- \c ecommerce_analytics
-- In pgAdmin 4: Right-click 'ecommerce_analytics' -> Query Tool, then run schema.sql.
