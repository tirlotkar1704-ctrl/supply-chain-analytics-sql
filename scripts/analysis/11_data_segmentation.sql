/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 11_data_segmentation.sql
  Purpose: Segment customers, products, orders, and markets
           into meaningful business categories using
           CASE WHEN logic and CTE calculations.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. CUSTOMER SEGMENTATION BY VALUE & ACTIVITY
--    VIP / Regular / New / Inactive
-- =========================================================

;WITH customer_metrics AS (
    SELECT
        f.customer_id,
        c.customer_name,
        c.customer_segment,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.revenue) AS total_revenue,
        SUM(f.profit) AS total_profit,
        MIN(f.order_date_key) AS first_order_date,
        MAX(f.order_date_key) AS last_order_date,
        DATEDIFF(MONTH, MIN(f.order_date_key), MAX(f.order_date_key)) AS lifespan_months,
        DATEDIFF(MONTH, MAX(f.order_date_key),
            (SELECT MAX(order_date_key) FROM gold.fact_orders)) AS months_since_last_order
    FROM gold.fact_orders f
    INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
    GROUP BY f.customer_id, c.customer_name, c.customer_segment
)
SELECT
    customer_id,
    customer_name,
    customer_segment,
    total_orders,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    lifespan_months,
    months_since_last_order,
    CASE
        WHEN total_revenue > 10000 AND lifespan_months >= 6 THEN 'VIP'
        WHEN months_since_last_order > 12 THEN 'Inactive'
        WHEN lifespan_months <= 3 AND total_orders <= 2 THEN 'New'
        ELSE 'Regular'
    END AS value_segment
FROM customer_metrics
ORDER BY total_revenue DESC;

-- =========================================================
-- 2. PRODUCT SEGMENTATION BY REVENUE PERFORMANCE
--    High Performer / Mid Performer / Low Performer
-- =========================================================

;WITH product_metrics AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_name,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.revenue) AS total_revenue,
        SUM(f.profit) AS total_profit,
        SUM(f.quantity) AS total_quantity
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.product_id, p.product_name, p.category_name
)
SELECT
    product_id,
    product_name,
    category_name,
    total_orders,
    total_quantity,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_profit, 'N2') AS total_profit,
    CASE
        WHEN total_revenue > 50000 THEN 'High Performer'
        WHEN total_revenue BETWEEN 15000 AND 50000 THEN 'Mid Performer'
        ELSE 'Low Performer'
    END AS product_tier
FROM product_metrics
ORDER BY total_revenue DESC;

-- =========================================================
-- 3. ORDER VALUE SEGMENTATION
--    Small / Medium / Large / Bulk
-- =========================================================

;WITH order_values AS (
    SELECT
        order_id,
        SUM(revenue) AS order_revenue,
        SUM(quantity) AS total_items,
        SUM(profit) AS order_profit
    FROM gold.fact_orders
    GROUP BY order_id
)
SELECT
    CASE
        WHEN order_revenue < 200 THEN 'Small (<$200)'
        WHEN order_revenue BETWEEN 200 AND 500 THEN 'Medium ($200-$500)'
        WHEN order_revenue BETWEEN 500 AND 1000 THEN 'Large ($500-$1000)'
        ELSE 'Bulk (>$1000)'
    END AS order_size_segment,
    COUNT(*) AS order_count,
    FORMAT(SUM(order_revenue), 'N2') AS total_revenue,
    FORMAT(AVG(order_revenue), 'N2') AS avg_order_value,
    FORMAT(AVG(order_profit), 'N2') AS avg_order_profit
FROM order_values
GROUP BY
    CASE
        WHEN order_revenue < 200 THEN 'Small (<$200)'
        WHEN order_revenue BETWEEN 200 AND 500 THEN 'Medium ($200-$500)'
        WHEN order_revenue BETWEEN 500 AND 1000 THEN 'Large ($500-$1000)'
        ELSE 'Bulk (>$1000)'
    END
ORDER BY MIN(order_revenue);

-- =========================================================
-- 4. MARKET SEGMENTATION BY REVENUE TIER
-- =========================================================

;WITH market_metrics AS (
    SELECT
        g.market,
        g.order_country,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.revenue) AS total_revenue,
        SUM(f.profit) AS total_profit
    FROM gold.fact_orders f
    INNER JOIN gold.dim_geography g ON f.geo_id = g.geo_id
    GROUP BY g.market, g.order_country
)
SELECT
    market,
    order_country,
    total_orders,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    CASE
        WHEN total_revenue > 100000 THEN 'High Revenue Country'
        WHEN total_revenue BETWEEN 50000 AND 100000 THEN 'Medium Revenue Country'
        ELSE 'Emerging Country'
    END AS country_tier
FROM market_metrics
ORDER BY total_revenue DESC;

-- =========================================================
-- 5. SHIPPING RISK SEGMENTATION
--    Reliable / At Risk / Problematic
-- =========================================================

;WITH shipping_stats AS (
    SELECT
        shipping_mode,
        delivery_status,
        COUNT(*) AS shipment_count,
        AVG(CAST(shipping_delay_days AS FLOAT)) AS avg_delay
    FROM gold.fact_shipping
    GROUP BY shipping_mode, delivery_status
)
SELECT
    shipping_mode,
    delivery_status,
    shipment_count,
    FORMAT(avg_delay, 'N2') AS avg_delay_days,
    CASE
        WHEN avg_delay <= 0 THEN 'Reliable'
        WHEN avg_delay BETWEEN 0 AND 2 THEN 'At Risk'
        ELSE 'Problematic'
    END AS risk_segment
FROM shipping_stats
ORDER BY shipping_mode, avg_delay DESC;

-- =========================================================
-- 6. DISCOUNT SEGMENTATION
--    No Discount / Low / Medium / High
-- =========================================================

SELECT
    CASE
        WHEN discount_rate = 0 THEN 'No Discount'
        WHEN discount_rate > 0 AND discount_rate <= 0.05 THEN 'Low Discount (0-5%)'
        WHEN discount_rate > 0.05 AND discount_rate <= 0.15 THEN 'Medium Discount (5-15%)'
        ELSE 'High Discount (>15%)'
    END AS discount_segment,
    COUNT(*) AS order_item_count,
    FORMAT(SUM(revenue), 'N2') AS total_revenue,
    FORMAT(SUM(profit), 'N2') AS total_profit,
    FORMAT(AVG(profit_ratio), 'N4') AS avg_profit_ratio
FROM gold.fact_orders
GROUP BY
    CASE
        WHEN discount_rate = 0 THEN 'No Discount'
        WHEN discount_rate > 0 AND discount_rate <= 0.05 THEN 'Low Discount (0-5%)'
        WHEN discount_rate > 0.05 AND discount_rate <= 0.15 THEN 'Medium Discount (5-15%)'
        ELSE 'High Discount (>15%)'
    END
ORDER BY SUM(revenue) DESC;
