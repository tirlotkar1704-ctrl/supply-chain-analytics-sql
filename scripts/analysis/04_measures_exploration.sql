/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 04_measures_exploration.sql
  Purpose: Calculate high-level KPIs and aggregated metrics
           for a quick business health snapshot.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. CORE BUSINESS KPIs
-- =========================================================

SELECT
    'Total Revenue'         AS metric,
    FORMAT(SUM(revenue), 'N2') AS value
FROM gold.fact_orders
UNION ALL
SELECT 'Total Profit',     FORMAT(SUM(profit), 'N2')
FROM gold.fact_orders
UNION ALL
SELECT 'Total Order Items', FORMAT(COUNT(*), 'N0')
FROM gold.fact_orders
UNION ALL
SELECT 'Total Distinct Orders', FORMAT(COUNT(DISTINCT order_id), 'N0')
FROM gold.fact_orders
UNION ALL
SELECT 'Total Customers',  FORMAT(COUNT(*), 'N0')
FROM gold.dim_customers
UNION ALL
SELECT 'Total Products',   FORMAT(COUNT(*), 'N0')
FROM gold.dim_products
UNION ALL
SELECT 'Total Quantity Sold', FORMAT(SUM(quantity), 'N0')
FROM gold.fact_orders
UNION ALL
SELECT 'Average Order Value', FORMAT(AVG(revenue), 'N2')
FROM gold.fact_orders
UNION ALL
SELECT 'Average Profit Per Item', FORMAT(AVG(profit), 'N2')
FROM gold.fact_orders
UNION ALL
SELECT 'Average Discount Rate', FORMAT(AVG(discount_rate) * 100, 'N2') + '%'
FROM gold.fact_orders
UNION ALL
SELECT 'Overall Profit Margin %', FORMAT(
    SUM(profit) * 100.0 / NULLIF(SUM(revenue), 0), 'N2') + '%'
FROM gold.fact_orders;

-- =========================================================
-- 2. SHIPPING & DELIVERY KPIs
-- =========================================================

SELECT
    'Total Shipments'       AS metric,
    FORMAT(COUNT(*), 'N0')  AS value
FROM gold.fact_shipping
UNION ALL
SELECT 'Avg Actual Shipping Days', FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N1')
FROM gold.fact_shipping
UNION ALL
SELECT 'Avg Scheduled Shipping Days', FORMAT(AVG(CAST(scheduled_shipping_days AS FLOAT)), 'N1')
FROM gold.fact_shipping
UNION ALL
SELECT 'Late Delivery Rate %',
    FORMAT(
        SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        'N2') + '%'
FROM gold.fact_shipping
UNION ALL
SELECT 'Avg Delay (Days)', FORMAT(AVG(CAST(shipping_delay_days AS FLOAT)), 'N2')
FROM gold.fact_shipping
WHERE shipping_delay_days > 0;

-- =========================================================
-- 3. WEB TRAFFIC KPIs
-- =========================================================

SELECT
    'Total Page Views'      AS metric,
    FORMAT(COUNT(*), 'N0')  AS value
FROM gold.fact_access_logs
UNION ALL
SELECT 'Unique IP Addresses', FORMAT(COUNT(DISTINCT ip_address), 'N0')
FROM gold.fact_access_logs
UNION ALL
SELECT 'Unique Products Viewed', FORMAT(COUNT(DISTINCT product_name), 'N0')
FROM gold.fact_access_logs
UNION ALL
SELECT 'Unique Categories Browsed', FORMAT(COUNT(DISTINCT category), 'N0')
FROM gold.fact_access_logs;

-- =========================================================
-- 4. REVENUE PER CUSTOMER STATS
-- =========================================================

SELECT
    FORMAT(AVG(customer_revenue), 'N2')    AS avg_revenue_per_customer,
    FORMAT(MAX(customer_revenue), 'N2')    AS max_revenue_per_customer,
    FORMAT(MIN(customer_revenue), 'N2')    AS min_revenue_per_customer,
    FORMAT(STDEV(customer_revenue), 'N2')  AS stddev_revenue
FROM (
    SELECT customer_id, SUM(revenue) AS customer_revenue
    FROM gold.fact_orders
    GROUP BY customer_id
) cust_rev;
