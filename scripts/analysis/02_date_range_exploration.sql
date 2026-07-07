/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 02_date_range_exploration.sql
  Purpose: Determine temporal boundaries, data coverage
           periods, and historical range across fact tables.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. ORDER DATE RANGE
-- =========================================================

SELECT
    'fact_orders' AS source_table,
    MIN(order_date_key) AS earliest_date,
    MAX(order_date_key) AS latest_date,
    DATEDIFF(DAY, MIN(order_date_key), MAX(order_date_key)) AS total_days,
    DATEDIFF(MONTH, MIN(order_date_key), MAX(order_date_key)) AS total_months,
    DATEDIFF(YEAR, MIN(order_date_key), MAX(order_date_key)) AS total_years
FROM gold.fact_orders;

-- =========================================================
-- 2. SHIPPING DATE RANGE
-- =========================================================

SELECT
    'fact_shipping' AS source_table,
    MIN(order_date_key) AS earliest_order_date,
    MAX(order_date_key) AS latest_order_date,
    MIN(shipping_date_key) AS earliest_ship_date,
    MAX(shipping_date_key) AS latest_ship_date,
    DATEDIFF(DAY, MIN(order_date_key), MAX(shipping_date_key)) AS total_span_days
FROM gold.fact_shipping;

-- =========================================================
-- 3. ACCESS LOG DATE RANGE
-- =========================================================

SELECT
    'fact_access_logs' AS source_table,
    MIN(access_date_key) AS earliest_access,
    MAX(access_date_key) AS latest_access,
    DATEDIFF(DAY, MIN(access_date_key), MAX(access_date_key)) AS total_days,
    DATEDIFF(MONTH, MIN(access_date_key), MAX(access_date_key)) AS total_months
FROM gold.fact_access_logs;

-- =========================================================
-- 4. ORDERS PER YEAR BREAKDOWN
-- =========================================================

SELECT
    YEAR(order_date_key) AS order_year,
    COUNT(*) AS total_order_items,
    COUNT(DISTINCT order_id) AS distinct_orders,
    FORMAT(SUM(revenue), 'N2') AS total_revenue
FROM gold.fact_orders
GROUP BY YEAR(order_date_key)
ORDER BY order_year;

-- =========================================================
-- 5. ORDERS PER MONTH (MOST RECENT 2 YEARS)
-- =========================================================

SELECT
    FORMAT(order_date_key, 'yyyy-MM') AS year_month,
    COUNT(*) AS total_order_items,
    COUNT(DISTINCT order_id) AS distinct_orders
FROM gold.fact_orders
WHERE order_date_key >= DATEADD(YEAR, -2, (SELECT MAX(order_date_key) FROM gold.fact_orders))
GROUP BY FORMAT(order_date_key, 'yyyy-MM')
ORDER BY year_month;
