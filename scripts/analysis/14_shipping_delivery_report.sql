/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 14_shipping_delivery_report.sql
  Purpose: Comprehensive shipping & delivery analytics view
           with delay analysis, mode performance, regional
           patterns, and risk identification.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- Drop existing view if present
IF OBJECT_ID('gold.report_shipping', 'V') IS NOT NULL
    DROP VIEW gold.report_shipping;
GO

CREATE VIEW gold.report_shipping AS

WITH shipping_base AS (
    SELECT
        fs.order_id,
        fs.order_item_id,
        fs.order_date_key,
        fs.shipping_date_key,
        fs.actual_shipping_days,
        fs.scheduled_shipping_days,
        fs.shipping_delay_days,
        fs.delivery_status,
        fs.late_delivery_risk,
        fs.shipping_mode,
        fs.delivery_timeliness,
        fo.customer_id,
        fo.product_id,
        fo.revenue,
        fo.profit,
        fo.market,
        fo.order_status
    FROM gold.fact_shipping fs
    INNER JOIN gold.fact_orders fo ON fs.order_item_id = fo.order_item_id
)

SELECT
    sb.order_item_id,
    sb.order_id,
    sb.customer_id,
    sb.product_id,
    dc.customer_name,
    dc.customer_segment,
    dp.product_name,
    dp.category_name,
    sb.order_date_key,
    sb.shipping_date_key,
    sb.shipping_mode,
    sb.delivery_status,
    sb.delivery_timeliness,
    sb.actual_shipping_days,
    sb.scheduled_shipping_days,
    sb.shipping_delay_days,
    sb.late_delivery_risk,
    sb.market,
    sb.order_status,
    FORMAT(sb.revenue, 'N2') AS revenue,
    FORMAT(sb.profit, 'N2') AS profit,

    -- Delay severity classification
    CASE
        WHEN sb.shipping_delay_days <= 0 THEN 'No Delay'
        WHEN sb.shipping_delay_days = 1 THEN '1 Day Late'
        WHEN sb.shipping_delay_days = 2 THEN '2 Days Late'
        WHEN sb.shipping_delay_days BETWEEN 3 AND 5 THEN '3-5 Days Late'
        ELSE '5+ Days Late'
    END AS delay_severity

FROM shipping_base sb
INNER JOIN gold.dim_customers dc ON sb.customer_id = dc.customer_id
INNER JOIN gold.dim_products dp ON sb.product_id = dp.product_id;
GO

-- =========================================================
-- SHIPPING ANALYSIS QUERIES
-- =========================================================

-- ---------------------------------------------------------
-- 1. OVERALL DELIVERY PERFORMANCE DASHBOARD
-- ---------------------------------------------------------

SELECT
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS late_rate,
    FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N2') AS avg_actual_days,
    FORMAT(AVG(CAST(scheduled_shipping_days AS FLOAT)), 'N2') AS avg_scheduled_days,
    FORMAT(AVG(CAST(shipping_delay_days AS FLOAT)), 'N2') AS avg_delay_days
FROM gold.report_shipping;

-- ---------------------------------------------------------
-- 2. DELIVERY PERFORMANCE BY SHIPPING MODE
-- ---------------------------------------------------------

SELECT
    shipping_mode,
    COUNT(*) AS shipment_count,
    FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N1') AS avg_actual_days,
    FORMAT(AVG(CAST(scheduled_shipping_days AS FLOAT)), 'N1') AS avg_scheduled_days,
    SUM(CASE WHEN delivery_timeliness = 'On Time' THEN 1 ELSE 0 END) AS on_time,
    SUM(CASE WHEN delivery_timeliness = 'Slightly Late' THEN 1 ELSE 0 END) AS slightly_late,
    SUM(CASE WHEN delivery_timeliness = 'Very Late' THEN 1 ELSE 0 END) AS very_late,
    FORMAT(SUM(CASE WHEN delivery_timeliness = 'On Time' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS on_time_rate
FROM gold.report_shipping
GROUP BY shipping_mode
ORDER BY COUNT(*) DESC;

-- ---------------------------------------------------------
-- 3. DELIVERY PERFORMANCE BY MARKET
-- ---------------------------------------------------------

SELECT
    market,
    COUNT(*) AS shipment_count,
    FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N1') AS avg_actual_days,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS late_rate
FROM gold.report_shipping
GROUP BY market
ORDER BY SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) DESC;

-- ---------------------------------------------------------
-- 4. DELAY SEVERITY DISTRIBUTION
-- ---------------------------------------------------------

SELECT
    delay_severity,
    COUNT(*) AS shipment_count,
    FORMAT(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 'N2') + '%' AS pct_of_total
FROM gold.report_shipping
GROUP BY delay_severity
ORDER BY
    CASE delay_severity
        WHEN 'No Delay' THEN 1
        WHEN '1 Day Late' THEN 2
        WHEN '2 Days Late' THEN 3
        WHEN '3-5 Days Late' THEN 4
        WHEN '5+ Days Late' THEN 5
    END;

-- ---------------------------------------------------------
-- 5. CATEGORIES MOST AFFECTED BY LATE DELIVERY
-- ---------------------------------------------------------

SELECT
    category_name,
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS late_rate,
    FORMAT(AVG(CAST(shipping_delay_days AS FLOAT)), 'N2') AS avg_delay_days
FROM gold.report_shipping
GROUP BY category_name
ORDER BY SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) DESC;

-- ---------------------------------------------------------
-- 6. LATE DELIVERY IMPACT ON REVENUE
-- ---------------------------------------------------------

SELECT
    delivery_timeliness,
    COUNT(*) AS order_count,
    FORMAT(SUM(CAST(REPLACE(REPLACE(revenue, ',', ''), ' ', '') AS FLOAT)), 'N2') AS total_revenue,
    FORMAT(SUM(CAST(REPLACE(REPLACE(profit, ',', ''), ' ', '') AS FLOAT)), 'N2') AS total_profit,
    FORMAT(AVG(CAST(REPLACE(REPLACE(revenue, ',', ''), ' ', '') AS FLOAT)), 'N2') AS avg_order_value
FROM gold.report_shipping
GROUP BY delivery_timeliness
ORDER BY
    CASE delivery_timeliness
        WHEN 'On Time' THEN 1
        WHEN 'Slightly Late' THEN 2
        WHEN 'Very Late' THEN 3
    END;

-- ---------------------------------------------------------
-- 7. MONTHLY LATE DELIVERY TREND
-- ---------------------------------------------------------

SELECT
    FORMAT(order_date_key, 'yyyy-MM') AS year_month,
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_count,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS late_rate
FROM gold.report_shipping
GROUP BY FORMAT(order_date_key, 'yyyy-MM')
ORDER BY year_month;

-- ---------------------------------------------------------
-- 8. SHIPPING MODE + ORDER STATUS CROSS-ANALYSIS
-- ---------------------------------------------------------

SELECT
    shipping_mode,
    order_status,
    COUNT(*) AS order_count,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries
FROM gold.report_shipping
GROUP BY shipping_mode, order_status
ORDER BY shipping_mode, COUNT(*) DESC;

-- ---------------------------------------------------------
-- 9. CUSTOMER SEGMENTS MOST AFFECTED BY DELAYS
-- ---------------------------------------------------------

SELECT
    customer_segment,
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
    FORMAT(SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 'N2') + '%' AS late_rate,
    FORMAT(AVG(CAST(actual_shipping_days AS FLOAT)), 'N1') AS avg_actual_days
FROM gold.report_shipping
GROUP BY customer_segment
ORDER BY SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) DESC;
GO
