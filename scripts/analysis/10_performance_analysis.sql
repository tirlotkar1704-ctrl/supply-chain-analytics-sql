/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 10_performance_analysis.sql
  Purpose: Compare performance against averages and
           benchmarks. Track year-over-year (YoY) changes.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. YEARLY REVENUE: YoY COMPARISON
-- =========================================================

;WITH yearly_revenue AS (
    SELECT
        YEAR(order_date_key) AS order_year,
        SUM(revenue) AS total_revenue,
        SUM(profit) AS total_profit,
        COUNT(DISTINCT order_id) AS total_orders
    FROM gold.fact_orders
    GROUP BY YEAR(order_date_key)
)
SELECT
    order_year,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(LAG(total_revenue) OVER (ORDER BY order_year), 'N2') AS prev_year_revenue,
    FORMAT(total_revenue - LAG(total_revenue) OVER (ORDER BY order_year), 'N2') AS revenue_change,
    CASE
        WHEN LAG(total_revenue) OVER (ORDER BY order_year) IS NULL THEN 'N/A'
        WHEN total_revenue > LAG(total_revenue) OVER (ORDER BY order_year) THEN 'Increase'
        WHEN total_revenue < LAG(total_revenue) OVER (ORDER BY order_year) THEN 'Decrease'
        ELSE 'No Change'
    END AS yoy_trend,
    FORMAT(
        CASE WHEN LAG(total_revenue) OVER (ORDER BY order_year) > 0
            THEN (total_revenue - LAG(total_revenue) OVER (ORDER BY order_year))
                * 100.0 / LAG(total_revenue) OVER (ORDER BY order_year)
            ELSE NULL
        END, 'N2') + '%' AS yoy_pct_change,
    total_orders
FROM yearly_revenue
ORDER BY order_year;

-- =========================================================
-- 2. CATEGORY PERFORMANCE VS AVERAGE
-- =========================================================

;WITH category_perf AS (
    SELECT
        p.category_name,
        SUM(f.revenue) AS total_revenue,
        AVG(SUM(f.revenue)) OVER () AS avg_category_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.category_name
)
SELECT
    category_name,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(avg_category_revenue, 'N2') AS avg_category_revenue,
    FORMAT(total_revenue - avg_category_revenue, 'N2') AS diff_from_avg,
    CASE
        WHEN total_revenue >= avg_category_revenue THEN 'Above Average'
        ELSE 'Below Average'
    END AS performance_level
FROM category_perf
ORDER BY total_revenue DESC;

-- =========================================================
-- 3. MARKET PERFORMANCE VS AVERAGE
-- =========================================================

;WITH market_perf AS (
    SELECT
        market,
        SUM(revenue) AS total_revenue,
        SUM(profit) AS total_profit,
        AVG(SUM(revenue)) OVER () AS avg_market_revenue
    FROM gold.fact_orders
    GROUP BY market
)
SELECT
    market,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(avg_market_revenue, 'N2') AS avg_market_revenue,
    FORMAT(total_revenue - avg_market_revenue, 'N2') AS diff_from_avg,
    CASE
        WHEN total_revenue >= avg_market_revenue THEN 'Above Average'
        ELSE 'Below Average'
    END AS performance_level,
    FORMAT(total_profit * 100.0 / NULLIF(total_revenue, 0), 'N2') + '%' AS profit_margin
FROM market_perf
ORDER BY total_revenue DESC;

-- =========================================================
-- 4. MONTHLY REVENUE: MONTH-OVER-MONTH COMPARISON
-- =========================================================

;WITH monthly_revenue AS (
    SELECT
        FORMAT(order_date_key, 'yyyy-MM') AS year_month,
        SUM(revenue) AS total_revenue
    FROM gold.fact_orders
    GROUP BY FORMAT(order_date_key, 'yyyy-MM')
)
SELECT
    year_month,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(LAG(total_revenue) OVER (ORDER BY year_month), 'N2') AS prev_month_revenue,
    FORMAT(total_revenue - LAG(total_revenue) OVER (ORDER BY year_month), 'N2') AS mom_change,
    CASE
        WHEN LAG(total_revenue) OVER (ORDER BY year_month) IS NULL THEN 'N/A'
        WHEN total_revenue > LAG(total_revenue) OVER (ORDER BY year_month) THEN 'Growth'
        WHEN total_revenue < LAG(total_revenue) OVER (ORDER BY year_month) THEN 'Decline'
        ELSE 'Flat'
    END AS mom_trend
FROM monthly_revenue
ORDER BY year_month;

-- =========================================================
-- 5. SHIPPING MODE PERFORMANCE: ON-TIME RATE
-- =========================================================

;WITH mode_performance AS (
    SELECT
        shipping_mode,
        COUNT(*) AS total_shipments,
        SUM(CASE WHEN delivery_timeliness = 'On Time' THEN 1 ELSE 0 END) AS on_time_count,
        SUM(CASE WHEN delivery_timeliness = 'Slightly Late' THEN 1 ELSE 0 END) AS slightly_late,
        SUM(CASE WHEN delivery_timeliness = 'Very Late' THEN 1 ELSE 0 END) AS very_late,
        AVG(CAST(actual_shipping_days AS FLOAT)) AS avg_shipping_days
    FROM gold.fact_shipping
    GROUP BY shipping_mode
)
SELECT
    shipping_mode,
    total_shipments,
    FORMAT(on_time_count * 100.0 / total_shipments, 'N2') + '%' AS on_time_rate,
    FORMAT(slightly_late * 100.0 / total_shipments, 'N2') + '%' AS slightly_late_rate,
    FORMAT(very_late * 100.0 / total_shipments, 'N2') + '%' AS very_late_rate,
    FORMAT(avg_shipping_days, 'N1') AS avg_shipping_days,
    CASE
        WHEN on_time_count * 100.0 / total_shipments >= 50 THEN 'Good'
        WHEN on_time_count * 100.0 / total_shipments >= 30 THEN 'Needs Improvement'
        ELSE 'Poor'
    END AS performance_rating
FROM mode_performance
ORDER BY on_time_count * 100.0 / total_shipments DESC;

-- =========================================================
-- 6. CUSTOMER SEGMENT: YoY REVENUE PERFORMANCE
-- =========================================================

;WITH segment_yearly AS (
    SELECT
        c.customer_segment,
        YEAR(f.order_date_key) AS order_year,
        SUM(f.revenue) AS total_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
    GROUP BY c.customer_segment, YEAR(f.order_date_key)
)
SELECT
    customer_segment,
    order_year,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(LAG(total_revenue) OVER (PARTITION BY customer_segment ORDER BY order_year), 'N2') AS prev_year_revenue,
    CASE
        WHEN LAG(total_revenue) OVER (PARTITION BY customer_segment ORDER BY order_year) IS NULL THEN 'N/A'
        WHEN total_revenue > LAG(total_revenue) OVER (PARTITION BY customer_segment ORDER BY order_year) THEN 'Growth'
        ELSE 'Decline'
    END AS yoy_trend
FROM segment_yearly
ORDER BY customer_segment, order_year;
