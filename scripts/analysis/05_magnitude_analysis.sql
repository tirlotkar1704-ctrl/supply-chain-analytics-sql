/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 05_magnitude_analysis.sql
  Purpose: Quantify and group data by key dimensions to
           understand scale and distribution patterns.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. REVENUE BY MARKET
-- =========================================================

SELECT
    f.market,
    COUNT(DISTINCT f.order_id) AS total_orders,
    COUNT(DISTINCT f.customer_id) AS total_customers,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit,
    FORMAT(AVG(f.revenue), 'N2') AS avg_order_value
FROM gold.fact_orders f
GROUP BY f.market
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 2. REVENUE BY CUSTOMER SEGMENT
-- =========================================================

SELECT
    c.customer_segment,
    COUNT(DISTINCT f.customer_id) AS total_customers,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit,
    FORMAT(SUM(f.revenue) / COUNT(DISTINCT f.customer_id), 'N2') AS revenue_per_customer
FROM gold.fact_orders f
INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
GROUP BY c.customer_segment
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 3. REVENUE BY PRODUCT CATEGORY
-- =========================================================

SELECT
    p.category_name,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_quantity,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit,
    FORMAT(AVG(f.unit_price), 'N2') AS avg_unit_price,
    FORMAT(AVG(f.discount_rate) * 100, 'N2') + '%' AS avg_discount_rate
FROM gold.fact_orders f
INNER JOIN gold.dim_products p ON f.product_id = p.product_id
GROUP BY p.category_name
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 4. REVENUE BY DEPARTMENT
-- =========================================================

SELECT
    ISNULL(p.department_name, 'Unknown') AS department,
    COUNT(DISTINCT f.product_id) AS product_count,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_products p ON f.product_id = p.product_id
GROUP BY p.department_name
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 5. ORDER VOLUME BY ORDER STATUS
-- =========================================================

SELECT
    order_status,
    COUNT(*) AS order_item_count,
    COUNT(DISTINCT order_id) AS distinct_orders,
    FORMAT(SUM(revenue), 'N2') AS total_revenue
FROM gold.fact_orders
GROUP BY order_status
ORDER BY COUNT(*) DESC;

-- =========================================================
-- 6. REVENUE BY PAYMENT TYPE
-- =========================================================

SELECT
    payment_type,
    COUNT(DISTINCT order_id) AS total_orders,
    FORMAT(SUM(revenue), 'N2') AS total_revenue,
    FORMAT(AVG(revenue), 'N2') AS avg_order_value
FROM gold.fact_orders
GROUP BY payment_type
ORDER BY SUM(revenue) DESC;

-- =========================================================
-- 7. SHIPMENT VOLUME BY SHIPPING MODE
-- =========================================================

SELECT
    shipping_mode,
    COUNT(*) AS shipment_count,
    FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N1') AS avg_actual_days,
    FORMAT(AVG(CAST(scheduled_shipping_days AS FLOAT)), 'N1') AS avg_scheduled_days,
    FORMAT(AVG(CAST(shipping_delay_days AS FLOAT)), 'N2') AS avg_delay_days,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N1') + '%' AS late_delivery_pct
FROM gold.fact_shipping
GROUP BY shipping_mode
ORDER BY shipment_count DESC;

-- =========================================================
-- 8. TOP 20 COUNTRIES BY REVENUE
-- =========================================================

SELECT TOP 20
    g.order_country,
    g.market,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_geography g ON f.geo_id = g.geo_id
GROUP BY g.order_country, g.market
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 9. WEB TRAFFIC BY CATEGORY
-- =========================================================

SELECT
    category,
    COUNT(*) AS page_views,
    COUNT(DISTINCT ip_address) AS unique_visitors
FROM gold.fact_access_logs
GROUP BY category
ORDER BY page_views DESC;

-- =========================================================
-- 10. WEB TRAFFIC BY HOUR OF DAY
-- =========================================================

SELECT
    access_hour,
    COUNT(*) AS page_views,
    COUNT(DISTINCT ip_address) AS unique_visitors
FROM gold.fact_access_logs
GROUP BY access_hour
ORDER BY access_hour;
