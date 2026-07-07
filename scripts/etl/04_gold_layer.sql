/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 04_gold_layer.sql
  Purpose: Gold Layer - Build business-ready star schema
           with dimension and fact tables for analytics.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- DROP EXISTING GOLD TABLES (for re-runnability)
-- =========================================================

IF OBJECT_ID('gold.fact_orders', 'U') IS NOT NULL DROP TABLE gold.fact_orders;
IF OBJECT_ID('gold.fact_shipping', 'U') IS NOT NULL DROP TABLE gold.fact_shipping;
IF OBJECT_ID('gold.fact_access_logs', 'U') IS NOT NULL DROP TABLE gold.fact_access_logs;
IF OBJECT_ID('gold.dim_customers', 'U') IS NOT NULL DROP TABLE gold.dim_customers;
IF OBJECT_ID('gold.dim_products', 'U') IS NOT NULL DROP TABLE gold.dim_products;
IF OBJECT_ID('gold.dim_geography', 'U') IS NOT NULL DROP TABLE gold.dim_geography;
IF OBJECT_ID('gold.dim_date', 'U') IS NOT NULL DROP TABLE gold.dim_date;
GO

-- =========================================================
-- DIMENSION TABLES
-- =========================================================

-- ---------------------------------------------------------
-- 1. DIM_CUSTOMERS
--    Customer attributes for slicing and dicing
-- ---------------------------------------------------------

SELECT
    ISNULL(c.customer_id, 0)                            AS customer_id,
    c.full_name                                         AS customer_name,
    c.first_name,
    c.last_name,
    c.customer_segment,
    c.city                                              AS customer_city,
    c.state                                             AS customer_state,
    c.country                                           AS customer_country
INTO gold.dim_customers
FROM silver.customers c;
GO

ALTER TABLE gold.dim_customers ADD CONSTRAINT PK_dim_customers PRIMARY KEY (customer_id);
GO

PRINT '>> gold.dim_customers created.';

-- ---------------------------------------------------------
-- 2. DIM_PRODUCTS
--    Product catalog dimension
-- ---------------------------------------------------------

SELECT
    ISNULL(p.product_id, 0)                             AS product_id,
    p.product_name,
    p.category_name,
    p.category_id,
    p.product_price,
    p.product_status,
    d.department_name
INTO gold.dim_products
FROM silver.products p
LEFT JOIN (
    -- Get the most common department for each product
    SELECT product_id, department_id,
        ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY COUNT(*) DESC) AS rn
    FROM silver.order_items
    GROUP BY product_id, department_id
) oi ON p.product_id = oi.product_id AND oi.rn = 1
LEFT JOIN silver.departments d ON oi.department_id = d.department_id;
GO

ALTER TABLE gold.dim_products ADD CONSTRAINT PK_dim_products PRIMARY KEY (product_id);
GO

PRINT '>> gold.dim_products created.';

-- ---------------------------------------------------------
-- 3. DIM_GEOGRAPHY
--    Unique order destinations for geographic analysis
-- ---------------------------------------------------------

SELECT
    ISNULL(CAST(ROW_NUMBER() OVER (ORDER BY order_country, order_state, order_city) AS BIGINT), 0) AS geo_id,
    order_city,
    order_state,
    order_country,
    order_region,
    market,
    latitude,
    longitude
INTO gold.dim_geography
FROM (
    SELECT DISTINCT
        order_city,
        order_state,
        order_country,
        order_region,
        market,
        ROUND(AVG(latitude), 4)  AS latitude,
        ROUND(AVG(longitude), 4) AS longitude
    FROM silver.orders
    GROUP BY order_city, order_state, order_country, order_region, market
) geo;
GO

ALTER TABLE gold.dim_geography ADD CONSTRAINT PK_dim_geography PRIMARY KEY (geo_id);
GO

PRINT '>> gold.dim_geography created.';

-- ---------------------------------------------------------
-- 4. DIM_DATE
--    Calendar dimension generated from order date range
-- ---------------------------------------------------------

;WITH date_range AS (
    SELECT
        CAST(MIN(order_date) AS DATE) AS start_date,
        CAST(MAX(order_date) AS DATE) AS end_date
    FROM silver.orders
),
date_series AS (
    SELECT start_date AS dt FROM date_range
    UNION ALL
    SELECT DATEADD(DAY, 1, dt)
    FROM date_series
    CROSS JOIN date_range
    WHERE dt < end_date
)
SELECT
    ISNULL(CAST(dt AS DATE), '19000101')                  AS date_key,
    YEAR(dt)                                            AS year,
    MONTH(dt)                                           AS month,
    DAY(dt)                                             AS day,
    DATEPART(QUARTER, dt)                               AS quarter,
    DATEPART(WEEKDAY, dt)                               AS day_of_week,
    DATENAME(MONTH, dt)                                 AS month_name,
    DATENAME(WEEKDAY, dt)                               AS day_name,
    CASE WHEN DATEPART(WEEKDAY, dt) IN (1, 7) THEN 1 ELSE 0 END AS is_weekend,
    FORMAT(dt, 'yyyy-MM')                               AS year_month
INTO gold.dim_date
FROM date_series
OPTION (MAXRECURSION 10000);
GO

ALTER TABLE gold.dim_date ADD CONSTRAINT PK_dim_date PRIMARY KEY (date_key);
GO

PRINT '>> gold.dim_date created.';

-- =========================================================
-- FACT TABLES
-- =========================================================

-- ---------------------------------------------------------
-- 5. FACT_ORDERS
--    Grain: one row per order item (line item level)
-- ---------------------------------------------------------

SELECT
    ISNULL(oi.order_item_id, 0)                          AS order_item_id,
    oi.order_id,
    oi.customer_id,
    oi.product_id,
    oi.category_id,
    oi.department_id,
    g.geo_id,
    CAST(o.order_date AS DATE)                          AS order_date_key,
    o.order_status,
    o.payment_type,
    o.market,
    oi.quantity,
    oi.unit_price,
    oi.discount_amount,
    oi.discount_rate,
    oi.sales                                            AS revenue,
    oi.item_total,
    oi.profit,
    oi.order_profit,
    oi.profit_ratio
INTO gold.fact_orders
FROM silver.order_items oi
INNER JOIN silver.orders o ON oi.order_id = o.order_id
LEFT JOIN gold.dim_geography g
    ON o.order_city = g.order_city
    AND o.order_state = g.order_state
    AND o.order_country = g.order_country;
GO

ALTER TABLE gold.fact_orders ADD CONSTRAINT PK_fact_orders PRIMARY KEY (order_item_id);
GO

-- Indexes for fact table performance
CREATE NONCLUSTERED INDEX IX_fact_orders_customer ON gold.fact_orders(customer_id);
CREATE NONCLUSTERED INDEX IX_fact_orders_product ON gold.fact_orders(product_id);
CREATE NONCLUSTERED INDEX IX_fact_orders_date ON gold.fact_orders(order_date_key);
CREATE NONCLUSTERED INDEX IX_fact_orders_geo ON gold.fact_orders(geo_id);
GO

PRINT '>> gold.fact_orders created.';

-- ---------------------------------------------------------
-- 6. FACT_SHIPPING
--    Grain: one row per shipped order item
-- ---------------------------------------------------------

SELECT
    ISNULL(s.order_item_id, 0)                          AS order_item_id,
    s.order_id,
    CAST(s.order_date AS DATE)                          AS order_date_key,
    CAST(s.shipping_date AS DATE)                       AS shipping_date_key,
    s.actual_shipping_days,
    s.scheduled_shipping_days,
    s.shipping_delay_days,
    s.delivery_status,
    s.late_delivery_risk,
    s.shipping_mode,
    s.delivery_timeliness
INTO gold.fact_shipping
FROM silver.shipping s;
GO

ALTER TABLE gold.fact_shipping ADD CONSTRAINT PK_fact_shipping PRIMARY KEY (order_item_id);
GO

CREATE NONCLUSTERED INDEX IX_fact_shipping_order ON gold.fact_shipping(order_id);
CREATE NONCLUSTERED INDEX IX_fact_shipping_date ON gold.fact_shipping(order_date_key);
GO

PRINT '>> gold.fact_shipping created.';

-- ---------------------------------------------------------
-- 7. FACT_ACCESS_LOGS
--    Grain: one row per page view event
-- ---------------------------------------------------------

SELECT
    ISNULL(CAST(ROW_NUMBER() OVER (ORDER BY access_date, access_hour) AS BIGINT), 0) AS access_id,
    al.product_name,
    al.category,
    CAST(al.access_date AS DATE)                        AS access_date_key,
    al.access_month,
    al.access_hour,
    al.department,
    al.ip_address,
    al.page_url
INTO gold.fact_access_logs
FROM silver.access_logs al;
GO

ALTER TABLE gold.fact_access_logs ADD CONSTRAINT PK_fact_access_logs PRIMARY KEY (access_id);
GO

CREATE NONCLUSTERED INDEX IX_fact_access_date ON gold.fact_access_logs(access_date_key);
GO

PRINT '>> gold.fact_access_logs created.';

-- =========================================================
-- VERIFY GOLD LAYER
-- =========================================================

SELECT 'gold.dim_customers' AS table_name, COUNT(*) AS row_count FROM gold.dim_customers
UNION ALL SELECT 'gold.dim_products', COUNT(*) FROM gold.dim_products
UNION ALL SELECT 'gold.dim_geography', COUNT(*) FROM gold.dim_geography
UNION ALL SELECT 'gold.dim_date', COUNT(*) FROM gold.dim_date
UNION ALL SELECT 'gold.fact_orders', COUNT(*) FROM gold.fact_orders
UNION ALL SELECT 'gold.fact_shipping', COUNT(*) FROM gold.fact_shipping
UNION ALL SELECT 'gold.fact_access_logs', COUNT(*) FROM gold.fact_access_logs;
GO

PRINT '>> Gold layer (star schema) completed successfully.';
GO
