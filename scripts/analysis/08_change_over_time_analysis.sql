/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 08_change_over_time_analysis.sql
  Purpose: Track trends and changes in key metrics over
           time. Identify seasonality and growth patterns.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. MONTHLY REVENUE TREND
-- =========================================================

SELECT
    d.year_month,
    COUNT(DISTINCT f.order_id) AS total_orders,
    COUNT(DISTINCT f.customer_id) AS active_customers,
    SUM(f.quantity) AS total_quantity,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year_month
ORDER BY d.year_month;

-- =========================================================
-- 2. YEARLY REVENUE TREND
-- =========================================================

SELECT
    d.year AS order_year,
    COUNT(DISTINCT f.order_id) AS total_orders,
    COUNT(DISTINCT f.customer_id) AS active_customers,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit,
    FORMAT(SUM(f.profit) * 100.0 / NULLIF(SUM(f.revenue), 0), 'N2') + '%' AS profit_margin
FROM gold.fact_orders f
INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year
ORDER BY d.year;

-- =========================================================
-- 3. QUARTERLY REVENUE TREND
-- =========================================================

SELECT
    d.year,
    d.quarter,
    CONCAT('Q', d.quarter, ' ', d.year) AS quarter_label,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year, d.quarter
ORDER BY d.year, d.quarter;

-- =========================================================
-- 4. MONTHLY LATE DELIVERY RATE TREND
-- =========================================================

SELECT
    FORMAT(s.order_date_key, 'yyyy-MM') AS year_month,
    COUNT(*) AS total_shipments,
    SUM(CASE WHEN s.late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
    FORMAT(
        SUM(CASE WHEN s.late_delivery_risk = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        'N2') + '%' AS late_delivery_rate
FROM gold.fact_shipping s
GROUP BY FORMAT(s.order_date_key, 'yyyy-MM')
ORDER BY year_month;

-- =========================================================
-- 5. MONTHLY CUSTOMER GROWTH TREND
-- =========================================================

;WITH monthly_new_customers AS (
    SELECT
        customer_id,
        FORMAT(MIN(order_date_key), 'yyyy-MM') AS first_order_month
    FROM gold.fact_orders
    GROUP BY customer_id
)
SELECT
    first_order_month,
    COUNT(*) AS new_customers,
    SUM(COUNT(*)) OVER (ORDER BY first_order_month ROWS UNBOUNDED PRECEDING) AS cumulative_customers
FROM monthly_new_customers
GROUP BY first_order_month
ORDER BY first_order_month;

-- =========================================================
-- 6. REVENUE BY DAY OF WEEK
-- =========================================================

SELECT
    d.day_name,
    d.day_of_week,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(AVG(f.revenue), 'N2') AS avg_order_value
FROM gold.fact_orders f
INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.day_name, d.day_of_week
ORDER BY d.day_of_week;

-- =========================================================
-- 7. WEEKEND VS WEEKDAY COMPARISON
-- =========================================================

SELECT
    CASE WHEN d.is_weekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(AVG(f.revenue), 'N2') AS avg_order_value,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.is_weekend
ORDER BY d.is_weekend;

-- =========================================================
-- 8. WEB TRAFFIC TREND BY MONTH
-- =========================================================

SELECT
    access_month,
    COUNT(*) AS page_views,
    COUNT(DISTINCT ip_address) AS unique_visitors,
    COUNT(DISTINCT product_name) AS products_viewed
FROM gold.fact_access_logs
GROUP BY access_month
ORDER BY page_views DESC;
