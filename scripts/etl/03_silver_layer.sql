/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 03_silver_layer.sql
  Purpose: Silver Layer - Clean, deduplicate, standardize,
           and normalize raw bronze data into structured
           relational tables.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- DROP EXISTING SILVER TABLES (for re-runnability)
-- =========================================================

IF OBJECT_ID('silver.orders', 'U') IS NOT NULL DROP TABLE silver.orders;
IF OBJECT_ID('silver.order_items', 'U') IS NOT NULL DROP TABLE silver.order_items;
IF OBJECT_ID('silver.customers', 'U') IS NOT NULL DROP TABLE silver.customers;
IF OBJECT_ID('silver.products', 'U') IS NOT NULL DROP TABLE silver.products;
IF OBJECT_ID('silver.departments', 'U') IS NOT NULL DROP TABLE silver.departments;
IF OBJECT_ID('silver.shipping', 'U') IS NOT NULL DROP TABLE silver.shipping;
IF OBJECT_ID('silver.access_logs', 'U') IS NOT NULL DROP TABLE silver.access_logs;
GO

-- =========================================================
-- 1. SILVER.CUSTOMERS
--    Deduplicated customer master from supply chain data
-- =========================================================

SELECT
    ISNULL([Customer Id], 0)                             AS customer_id,
    TRIM(CAST([Customer Fname] AS NVARCHAR(100)))       AS first_name,
    TRIM(CAST([Customer Lname] AS NVARCHAR(100)))       AS last_name,
    TRIM(CAST([Customer Fname] AS NVARCHAR(100))) + ' ' + TRIM(CAST([Customer Lname] AS NVARCHAR(100))) AS full_name,
    TRIM(CAST([Customer Email] AS NVARCHAR(200)))       AS email,
    TRIM(CAST([Customer Segment] AS NVARCHAR(50)))      AS customer_segment,
    TRIM(CAST([Customer City] AS NVARCHAR(100)))        AS city,
    TRIM(CAST([Customer State] AS NVARCHAR(100)))       AS state,
    TRIM(CAST([Customer Country] AS NVARCHAR(100)))     AS country,
    TRIM(CAST([Customer Street] AS NVARCHAR(200)))      AS street,
    TRIM(CAST([Customer Zipcode] AS NVARCHAR(20)))      AS zipcode
INTO silver.customers
FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY [Customer Id]
            ORDER BY [order date (DateOrders)] DESC
        ) AS rn
    FROM bronze.supply_chain_data
) t
WHERE rn = 1;
GO

PRINT '>> silver.customers created.';

-- =========================================================
-- 2. SILVER.PRODUCTS
--    Deduplicated product catalog
-- =========================================================

SELECT
    ISNULL([Product Card Id], 0)                        AS product_id,
    TRIM(CAST([Product Name] AS NVARCHAR(200)))         AS product_name,
    TRIM(CAST([Category Name] AS NVARCHAR(100)))        AS category_name,
    [Category Id]                                       AS category_id,
    [Product Category Id]                               AS product_category_id,
    [Product Price]                                     AS product_price,
    CASE
        WHEN [Product Status] = 0 THEN 'Available'
        WHEN [Product Status] = 1 THEN 'Not Available'
        ELSE 'Unknown'
    END                                                 AS product_status,
    TRIM(CAST([Product Description] AS NVARCHAR(MAX)))  AS product_description,
    TRIM(CAST([Product Image] AS NVARCHAR(500)))        AS product_image
INTO silver.products
FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY [Product Card Id]
            ORDER BY [order date (DateOrders)] DESC
        ) AS rn
    FROM bronze.supply_chain_data
) t
WHERE rn = 1;
GO

PRINT '>> silver.products created.';

-- =========================================================
-- 3. SILVER.DEPARTMENTS
--    Deduplicated department lookup
-- =========================================================

SELECT DISTINCT
    ISNULL([Department Id], 0)                          AS department_id,
    TRIM(CAST([Department Name] AS NVARCHAR(100)))      AS department_name
INTO silver.departments
FROM bronze.supply_chain_data
WHERE [Department Id] IS NOT NULL;
GO

PRINT '>> silver.departments created.';

-- =========================================================
-- 4. SILVER.ORDERS
--    Cleaned order header records (one row per order)
-- =========================================================

SELECT
    ISNULL([Order Id], 0)                               AS order_id,
    [Order Customer Id]                                 AS customer_id,
    TRY_CAST([order date (DateOrders)] AS DATETIME)     AS order_date,
    TRIM(CAST([Order Status] AS NVARCHAR(50)))           AS order_status,
    TRIM(CAST([Type] AS NVARCHAR(50)))                  AS payment_type,
    TRIM(CAST([Market] AS NVARCHAR(50)))                AS market,
    TRIM(CAST([Order City] AS NVARCHAR(100)))           AS order_city,
    TRIM(CAST([Order State] AS NVARCHAR(100)))          AS order_state,
    TRIM(CAST([Order Country] AS NVARCHAR(100)))        AS order_country,
    TRIM(CAST([Order Region] AS NVARCHAR(100)))         AS order_region,
    TRIM(CAST([Order Zipcode] AS NVARCHAR(20)))         AS order_zipcode,
    [Latitude]                                          AS latitude,
    [Longitude]                                         AS longitude
INTO silver.orders
FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY [Order Id]
            ORDER BY [Order Item Id]
        ) AS rn
    FROM bronze.supply_chain_data
) t
WHERE rn = 1;
GO

PRINT '>> silver.orders created.';

-- =========================================================
-- 5. SILVER.ORDER_ITEMS
--    Individual line items within each order
-- =========================================================

SELECT
    ISNULL([Order Item Id], 0)                          AS order_item_id,
    [Order Id]                                          AS order_id,
    [Order Customer Id]                                 AS customer_id,
    [Product Card Id]                                   AS product_id,
    [Category Id]                                       AS category_id,
    [Department Id]                                     AS department_id,
    [Order Item Quantity]                                AS quantity,
    [Order Item Product Price]                           AS unit_price,
    [Order Item Discount]                               AS discount_amount,
    [Order Item Discount Rate]                          AS discount_rate,
    [Sales]                                             AS sales,
    [Order Item Total]                                  AS item_total,
    [Benefit per order]                                 AS profit,
    [Order Profit Per Order]                            AS order_profit,
    [Order Item Profit Ratio]                           AS profit_ratio,
    [Sales per customer]                                AS sales_per_customer
INTO silver.order_items
FROM bronze.supply_chain_data;
GO

PRINT '>> silver.order_items created.';

-- =========================================================
-- 6. SILVER.SHIPPING
--    Shipping and delivery details per order item
-- =========================================================

SELECT
    [Order Item Id]                                     AS order_item_id,
    [Order Id]                                          AS order_id,
    TRY_CAST([order date (DateOrders)] AS DATETIME)     AS order_date,
    TRY_CAST([shipping date (DateOrders)] AS DATETIME)  AS shipping_date,
    [Days for shipping (real)]                          AS actual_shipping_days,
    [Days for shipment (scheduled)]                     AS scheduled_shipping_days,
    [Days for shipping (real)] - [Days for shipment (scheduled)] AS shipping_delay_days,
    TRIM(CAST([Delivery Status] AS NVARCHAR(50)))        AS delivery_status,
    [Late_delivery_risk]                                AS late_delivery_risk,
    TRIM(CAST([Shipping Mode] AS NVARCHAR(50)))         AS shipping_mode,
    CASE
        WHEN [Days for shipping (real)] <= [Days for shipment (scheduled)] THEN 'On Time'
        WHEN [Days for shipping (real)] - [Days for shipment (scheduled)] BETWEEN 1 AND 2 THEN 'Slightly Late'
        WHEN [Days for shipping (real)] - [Days for shipment (scheduled)] > 2 THEN 'Very Late'
        ELSE 'Unknown'
    END                                                 AS delivery_timeliness
INTO silver.shipping
FROM bronze.supply_chain_data;
GO

PRINT '>> silver.shipping created.';

-- =========================================================
-- 7. SILVER.ACCESS_LOGS
--    Cleaned web access logs
-- =========================================================

SELECT
    TRIM(CAST([Product] AS NVARCHAR(200)))               AS product_name,
    TRIM(CAST([Category] AS NVARCHAR(100)))             AS category,
    TRY_CAST([Date] AS DATETIME)                        AS access_date,
    TRIM(CAST([Month] AS NVARCHAR(20)))                 AS access_month,
    [Hour]                                              AS access_hour,
    TRIM(CAST([Department] AS NVARCHAR(100)))           AS department,
    TRIM(CAST([ip] AS NVARCHAR(50)))                    AS ip_address,
    TRIM(CAST([url] AS NVARCHAR(500)))                  AS page_url
INTO silver.access_logs
FROM bronze.access_logs
WHERE [Product] IS NOT NULL AND TRIM(CAST([Product] AS NVARCHAR(200))) <> '';
GO

PRINT '>> silver.access_logs created.';

-- =========================================================
-- 8. ADD PRIMARY KEYS AND INDEXES
-- =========================================================

-- Primary keys (ISNULL in SELECT INTO ensures columns are NOT NULL)
ALTER TABLE silver.customers ADD CONSTRAINT PK_silver_customers PRIMARY KEY (customer_id);
ALTER TABLE silver.products ADD CONSTRAINT PK_silver_products PRIMARY KEY (product_id);
ALTER TABLE silver.departments ADD CONSTRAINT PK_silver_departments PRIMARY KEY (department_id);
ALTER TABLE silver.orders ADD CONSTRAINT PK_silver_orders PRIMARY KEY (order_id);
ALTER TABLE silver.order_items ADD CONSTRAINT PK_silver_order_items PRIMARY KEY (order_item_id);
GO

-- Indexes for common joins and lookups
CREATE NONCLUSTERED INDEX IX_silver_orders_customer ON silver.orders(customer_id);
CREATE NONCLUSTERED INDEX IX_silver_orders_date ON silver.orders(order_date);
CREATE NONCLUSTERED INDEX IX_silver_order_items_order ON silver.order_items(order_id);
CREATE NONCLUSTERED INDEX IX_silver_order_items_product ON silver.order_items(product_id);
CREATE NONCLUSTERED INDEX IX_silver_shipping_order ON silver.shipping(order_id);
GO

-- =========================================================
-- 9. VERIFY ROW COUNTS
-- =========================================================

SELECT 'silver.customers' AS table_name, COUNT(*) AS row_count FROM silver.customers
UNION ALL SELECT 'silver.products', COUNT(*) FROM silver.products
UNION ALL SELECT 'silver.departments', COUNT(*) FROM silver.departments
UNION ALL SELECT 'silver.orders', COUNT(*) FROM silver.orders
UNION ALL SELECT 'silver.order_items', COUNT(*) FROM silver.order_items
UNION ALL SELECT 'silver.shipping', COUNT(*) FROM silver.shipping
UNION ALL SELECT 'silver.access_logs', COUNT(*) FROM silver.access_logs;
GO

PRINT '>> Silver layer completed successfully.';
GO
