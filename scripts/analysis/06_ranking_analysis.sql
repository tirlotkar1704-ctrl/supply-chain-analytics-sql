/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 06_ranking_analysis.sql
  Purpose: Rank entities (products, customers, regions)
           by performance metrics. Identify top and bottom
           performers.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. TOP 10 PRODUCTS BY REVENUE
-- =========================================================

SELECT TOP 10
    p.product_name,
    p.category_name,
    SUM(f.quantity) AS total_quantity,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_products p ON f.product_id = p.product_id
GROUP BY p.product_name, p.category_name
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 2. BOTTOM 10 PRODUCTS BY REVENUE (with min 10 orders)
-- =========================================================

SELECT TOP 10
    p.product_name,
    p.category_name,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_products p ON f.product_id = p.product_id
GROUP BY p.product_name, p.category_name
HAVING COUNT(DISTINCT f.order_id) >= 10
ORDER BY SUM(f.revenue) ASC;

-- =========================================================
-- 3. TOP 10 CUSTOMERS BY TOTAL SPENDING
-- =========================================================

SELECT TOP 10
    c.customer_name,
    c.customer_segment,
    c.customer_country,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue,
    FORMAT(SUM(f.profit), 'N2') AS total_profit
FROM gold.fact_orders f
INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
GROUP BY c.customer_name, c.customer_segment, c.customer_country
ORDER BY SUM(f.revenue) DESC;

-- =========================================================
-- 4. BOTTOM 10 CUSTOMERS BY SPENDING (with min 3 orders)
-- =========================================================

SELECT TOP 10
    c.customer_name,
    c.customer_segment,
    COUNT(DISTINCT f.order_id) AS total_orders,
    FORMAT(SUM(f.revenue), 'N2') AS total_revenue
FROM gold.fact_orders f
INNER JOIN gold.dim_customers c ON f.customer_id = c.customer_id
GROUP BY c.customer_name, c.customer_segment
HAVING COUNT(DISTINCT f.order_id) >= 3
ORDER BY SUM(f.revenue) ASC;

-- =========================================================
-- 5. TOP 10 MOST PROFITABLE PRODUCTS (RANKED)
-- =========================================================

;WITH product_profit AS (
    SELECT
        p.product_name,
        p.category_name,
        SUM(f.profit) AS total_profit,
        SUM(f.revenue) AS total_revenue,
        RANK() OVER (ORDER BY SUM(f.profit) DESC) AS profit_rank
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.product_name, p.category_name
)
SELECT
    profit_rank,
    product_name,
    category_name,
    FORMAT(total_profit, 'N2') AS total_profit,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_profit * 100.0 / NULLIF(total_revenue, 0), 'N2') + '%' AS profit_margin
FROM product_profit
WHERE profit_rank <= 10;

-- =========================================================
-- 6. TOP 10 LEAST PROFITABLE PRODUCTS (LOSS MAKERS)
-- =========================================================

;WITH product_loss AS (
    SELECT
        p.product_name,
        p.category_name,
        SUM(f.profit) AS total_profit,
        SUM(f.revenue) AS total_revenue,
        RANK() OVER (ORDER BY SUM(f.profit) ASC) AS loss_rank
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.product_name, p.category_name
)
SELECT
    loss_rank,
    product_name,
    category_name,
    FORMAT(total_profit, 'N2') AS total_profit,
    FORMAT(total_revenue, 'N2') AS total_revenue
FROM product_loss
WHERE loss_rank <= 10;

-- =========================================================
-- 7. CATEGORY RANKING BY REVENUE
-- =========================================================

;WITH category_ranked AS (
    SELECT
        p.category_name,
        SUM(f.revenue) AS total_revenue,
        SUM(f.profit) AS total_profit,
        COUNT(DISTINCT f.order_id) AS total_orders,
        DENSE_RANK() OVER (ORDER BY SUM(f.revenue) DESC) AS revenue_rank
    FROM gold.fact_orders f
    INNER JOIN gold.dim_products p ON f.product_id = p.product_id
    GROUP BY p.category_name
)
SELECT
    revenue_rank,
    category_name,
    FORMAT(total_revenue, 'N2') AS total_revenue,
    FORMAT(total_profit, 'N2') AS total_profit,
    total_orders
FROM category_ranked
ORDER BY revenue_rank;

-- =========================================================
-- 8. TOP 10 COUNTRIES BY ORDER VOLUME
-- =========================================================

;WITH country_ranked AS (
    SELECT
        g.order_country,
        g.market,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.revenue) AS total_revenue,
        RANK() OVER (ORDER BY COUNT(DISTINCT f.order_id) DESC) AS order_rank
    FROM gold.fact_orders f
    INNER JOIN gold.dim_geography g ON f.geo_id = g.geo_id
    GROUP BY g.order_country, g.market
)
SELECT
    order_rank,
    order_country,
    market,
    total_orders,
    FORMAT(total_revenue, 'N2') AS total_revenue
FROM country_ranked
WHERE order_rank <= 10;

-- =========================================================
-- 9. MOST VIEWED PRODUCTS ON WEBSITE
-- =========================================================

SELECT TOP 15
    product_name,
    category,
    COUNT(*) AS page_views,
    COUNT(DISTINCT ip_address) AS unique_visitors
FROM gold.fact_access_logs
GROUP BY product_name, category
ORDER BY page_views DESC;
