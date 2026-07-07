/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 09_cumulative_analysis.sql
  Purpose: Track cumulative growth, running totals, and
           moving averages over time to assess momentum.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. CUMULATIVE REVENUE GROWTH (MONTHLY)
-- =========================================================

;WITH monthly_revenue AS (
    SELECT
        d.year_month,
        SUM(f.revenue) AS monthly_revenue,
        AVG(f.revenue) AS avg_order_value
    FROM gold.fact_orders f
    INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
    GROUP BY d.year_month
)
SELECT
    year_month,
    FORMAT(monthly_revenue, 'N2') AS monthly_revenue,
    FORMAT(SUM(monthly_revenue) OVER (ORDER BY year_month), 'N2') AS cumulative_revenue,
    FORMAT(AVG(monthly_revenue) OVER (
        ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 'N2') AS moving_avg_3m_revenue,
    FORMAT(avg_order_value, 'N2') AS avg_order_value,
    FORMAT(AVG(avg_order_value) OVER (ORDER BY year_month), 'N2') AS running_avg_order_value
FROM monthly_revenue
ORDER BY year_month;

-- =========================================================
-- 2. CUMULATIVE PROFIT GROWTH (MONTHLY)
-- =========================================================

;WITH monthly_profit AS (
    SELECT
        d.year_month,
        SUM(f.profit) AS monthly_profit
    FROM gold.fact_orders f
    INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
    GROUP BY d.year_month
)
SELECT
    year_month,
    FORMAT(monthly_profit, 'N2') AS monthly_profit,
    FORMAT(SUM(monthly_profit) OVER (ORDER BY year_month), 'N2') AS cumulative_profit,
    FORMAT(AVG(monthly_profit) OVER (
        ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 'N2') AS moving_avg_3m_profit
FROM monthly_profit
ORDER BY year_month;

-- =========================================================
-- 3. CUMULATIVE ORDER COUNT (MONTHLY)
-- =========================================================

;WITH monthly_orders AS (
    SELECT
        d.year_month,
        COUNT(DISTINCT f.order_id) AS monthly_orders,
        COUNT(DISTINCT f.customer_id) AS monthly_customers
    FROM gold.fact_orders f
    INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
    GROUP BY d.year_month
)
SELECT
    year_month,
    monthly_orders,
    SUM(monthly_orders) OVER (ORDER BY year_month) AS cumulative_orders,
    monthly_customers,
    SUM(monthly_customers) OVER (ORDER BY year_month) AS cumulative_customer_transactions
FROM monthly_orders
ORDER BY year_month;

-- =========================================================
-- 4. CUMULATIVE REVENUE BY MARKET (YEARLY)
-- =========================================================

;WITH yearly_market_revenue AS (
    SELECT
        d.year,
        f.market,
        SUM(f.revenue) AS yearly_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_date d ON f.order_date_key = d.date_key
    GROUP BY d.year, f.market
)
SELECT
    year,
    market,
    FORMAT(yearly_revenue, 'N2') AS yearly_revenue,
    FORMAT(SUM(yearly_revenue) OVER (PARTITION BY market ORDER BY year), 'N2') AS cumulative_market_revenue
FROM yearly_market_revenue
ORDER BY market, year;

-- =========================================================
-- 5. CUMULATIVE LATE DELIVERIES OVER TIME
-- =========================================================

;WITH monthly_late AS (
    SELECT
        CONVERT(VARCHAR(7), order_date_key, 120) AS year_month,
        COUNT(*) AS total_shipments,
        SUM(CASE WHEN late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries
    FROM gold.fact_shipping
    GROUP BY CONVERT(VARCHAR(7), order_date_key, 120)
)
SELECT
    year_month,
    late_deliveries,
    total_shipments,
    SUM(late_deliveries) OVER (ORDER BY year_month) AS cumulative_late_deliveries,
    SUM(total_shipments) OVER (ORDER BY year_month) AS cumulative_total_shipments,
    FORMAT(
        SUM(late_deliveries) OVER (ORDER BY year_month) * 100.0 /
        NULLIF(SUM(total_shipments) OVER (ORDER BY year_month), 0),
    'N2') + '%' AS running_late_rate
FROM monthly_late
ORDER BY year_month;

-- =========================================================
-- 6. CUMULATIVE PAGE VIEWS (WEB TRAFFIC)
-- =========================================================

;WITH monthly_traffic AS (
    SELECT
        CONVERT(VARCHAR(7), access_date_key, 120) AS year_month,
        COUNT(*) AS page_views,
        COUNT(DISTINCT ip_address) AS unique_visitors
    FROM gold.fact_access_logs
    GROUP BY CONVERT(VARCHAR(7), access_date_key, 120)
)
SELECT
    year_month,
    page_views,
    SUM(page_views) OVER (ORDER BY year_month) AS cumulative_page_views,
    unique_visitors,
    FORMAT(AVG(CAST(page_views AS FLOAT)) OVER (
        ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 'N0') AS moving_avg_3m_views
FROM monthly_traffic
ORDER BY year_month;