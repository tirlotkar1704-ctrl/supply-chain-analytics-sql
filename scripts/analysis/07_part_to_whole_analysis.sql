/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 07_part_to_whole_analysis.sql
  Purpose: Analyze the contribution of individual parts
           (categories, products, regions) to overall totals
           using window functions.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. CATEGORY CONTRIBUTION TO TOTAL REVENUE
-- =========================================================

;WITH category_revenue AS (
    SELECT
        p.category_name,
        SUM(f.revenue) AS total_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.category_name
)
SELECT
    category_name,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_revenue * 100.0 / SUM(total_revenue) OVER(), 'N2') + '%' AS revenue_pct
FROM category_revenue
ORDER BY total_revenue DESC;

-- =========================================================
-- 2. MARKET CONTRIBUTION TO TOTAL REVENUE
-- =========================================================

;WITH market_revenue AS (
    SELECT
        f.market,
        SUM(f.revenue) AS total_revenue,
        SUM(f.profit) AS total_profit
    FROM gold.fact_orders f
    GROUP BY f.market
)
SELECT
    market,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_revenue * 100.0 / SUM(total_revenue) OVER(), 'N2') + '%' AS revenue_pct,
    FORMAT(total_profit, 'N2') AS total_profit,
    FORMAT(total_profit * 100.0 / SUM(total_profit) OVER(), 'N2') + '%' AS profit_pct
FROM market_revenue
ORDER BY total_revenue DESC;

-- =========================================================
-- 3. CUSTOMER SEGMENT CONTRIBUTION TO REVENUE & ORDERS
-- =========================================================

;WITH segment_stats AS (
    SELECT
        c.customer_segment,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.revenue) AS total_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
    GROUP BY c.customer_segment
)
SELECT
    customer_segment,
    total_orders,
    FORMAT(total_orders * 100.0 / SUM(total_orders) OVER(), 'N2') + '%' AS orders_pct,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_revenue * 100.0 / SUM(total_revenue) OVER(), 'N2') + '%' AS revenue_pct
FROM segment_stats
ORDER BY total_revenue DESC;

-- =========================================================
-- 4. TOP 10 PRODUCTS: SHARE OF TOTAL REVENUE
-- =========================================================

;WITH product_rev AS (
    SELECT
        p.product_name,
        p.category_name,
        SUM(f.revenue) AS product_revenue
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.product_name, p.category_name
)
SELECT TOP 10
    product_name,
    category_name,
    FORMAT(product_revenue, 'N2') AS product_revenue,
    FORMAT(product_revenue * 100.0 / SUM(product_revenue) OVER(), 'N2') + '%' AS revenue_share,
    FORMAT(SUM(product_revenue) OVER(ORDER BY product_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        * 100.0 / SUM(product_revenue) OVER(), 'N2') + '%' AS cumulative_share
FROM product_rev
ORDER BY product_revenue DESC;

-- =========================================================
-- 5. SHIPPING MODE CONTRIBUTION TO TOTAL SHIPMENTS
-- =========================================================

;WITH mode_stats AS (
    SELECT
        shipping_mode,
        COUNT(*) AS shipment_count
    FROM gold.fact_shipping
    GROUP BY shipping_mode
)
SELECT
    shipping_mode,
    shipment_count,
    FORMAT(shipment_count * 100.0 / SUM(shipment_count) OVER(), 'N2') + '%' AS shipment_pct
FROM mode_stats
ORDER BY shipment_count DESC;

-- =========================================================
-- 6. DELIVERY STATUS BREAKDOWN (PART-TO-WHOLE)
-- =========================================================

;WITH delivery_stats AS (
    SELECT
        delivery_status,
        COUNT(*) AS status_count
    FROM gold.fact_shipping
    GROUP BY delivery_status
)
SELECT
    delivery_status,
    status_count,
    FORMAT(status_count * 100.0 / SUM(status_count) OVER(), 'N2') + '%' AS pct_of_total
FROM delivery_stats
ORDER BY status_count DESC;

-- =========================================================
-- 7. PAYMENT TYPE CONTRIBUTION TO REVENUE
-- =========================================================

;WITH payment_revenue AS (
    SELECT
        payment_type,
        SUM(revenue) AS total_revenue,
        COUNT(DISTINCT order_id) AS total_orders
    FROM gold.fact_orders
    GROUP BY payment_type
)
SELECT
    payment_type,
    total_orders,
    FORMAT(total_orders * 100.0 / SUM(total_orders) OVER(), 'N2') + '%' AS order_pct,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_revenue * 100.0 / SUM(total_revenue) OVER(), 'N2') + '%' AS revenue_pct
FROM payment_revenue
ORDER BY total_revenue DESC;
