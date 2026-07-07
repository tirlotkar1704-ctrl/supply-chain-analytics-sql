/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 13_product_report.sql
  Purpose: Comprehensive product analytics view with
           revenue metrics, delivery impact, and smart
           product tier segmentation.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- Drop existing view if present
IF OBJECT_ID('gold.report_products', 'V') IS NOT NULL
    DROP VIEW gold.report_products;
GO

CREATE VIEW gold.report_products AS

WITH product_base AS (
    -- Core sales metrics per product
    SELECT
        f.product_id,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        COUNT(DISTINCT f.customer_id)           AS total_customers,
        SUM(f.quantity)                          AS total_quantity,
        SUM(f.revenue)                          AS total_revenue,
        SUM(f.profit)                           AS total_profit,
        AVG(f.revenue)                          AS avg_revenue_per_item,
        AVG(f.discount_rate)                    AS avg_discount_rate,
        MIN(f.order_date_key)                   AS first_sale_date,
        MAX(f.order_date_key)                   AS last_sale_date
    FROM gold.fact_orders f
    GROUP BY f.product_id
),

product_delivery AS (
    -- Delivery performance per product
    SELECT
        fo.product_id,
        COUNT(*) AS total_shipments,
        SUM(CASE WHEN fs.late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
        SUM(CASE WHEN fs.delivery_timeliness = 'Very Late' THEN 1 ELSE 0 END) AS very_late_deliveries,
        AVG(CAST(fs.actual_shipping_days AS FLOAT)) AS avg_shipping_days
    FROM gold.fact_orders fo
    INNER JOIN gold.fact_shipping fs ON fo.order_item_id = fs.order_item_id
    GROUP BY fo.product_id
),

product_market AS (
    -- Top market for each product
    SELECT
        product_id,
        market AS top_market
    FROM (
        SELECT
            product_id,
            market,
            ROW_NUMBER() OVER (
                PARTITION BY product_id
                ORDER BY SUM(revenue) DESC
            ) AS rn
        FROM gold.fact_orders
        GROUP BY product_id, market
    ) m
    WHERE rn = 1
),

product_web AS (
    -- Web traffic metrics per product
    SELECT
        product_name,
        COUNT(*) AS page_views,
        COUNT(DISTINCT ip_address) AS unique_visitors
    FROM gold.fact_access_logs
    GROUP BY product_name
)

SELECT
    -- Product Identity
    p.product_id,
    dp.product_name,
    dp.category_name,
    dp.department_name,
    dp.product_price                                    AS list_price,
    dp.product_status,

    -- Sales Metrics
    p.total_orders,
    p.total_customers,
    p.total_quantity,
    FORMAT(p.total_revenue, 'N2')                       AS total_revenue,
    FORMAT(p.total_profit, 'N2')                        AS total_profit,
    FORMAT(p.avg_revenue_per_item, 'N2')                AS avg_revenue_per_item,
    FORMAT(p.avg_discount_rate * 100, 'N2') + '%'       AS avg_discount_rate,
    FORMAT(p.total_profit * 100.0 / NULLIF(p.total_revenue, 0), 'N2') + '%' AS profit_margin,

    -- Lifecycle Metrics
    p.first_sale_date,
    p.last_sale_date,
    DATEDIFF(MONTH, p.first_sale_date, p.last_sale_date) AS active_months,
    DATEDIFF(MONTH, p.last_sale_date,
        (SELECT MAX(order_date_key) FROM gold.fact_orders)) AS months_since_last_sale,
    CASE
        WHEN DATEDIFF(MONTH, p.first_sale_date, p.last_sale_date) > 0
        THEN FORMAT(p.total_revenue / DATEDIFF(MONTH, p.first_sale_date, p.last_sale_date), 'N2')
        ELSE FORMAT(p.total_revenue, 'N2')
    END                                                 AS avg_monthly_revenue,

    -- Delivery Impact
    ISNULL(pd.total_shipments, 0)                       AS total_shipments,
    ISNULL(pd.late_deliveries, 0)                       AS late_deliveries,
    ISNULL(pd.very_late_deliveries, 0)                  AS very_late_deliveries,
    FORMAT(ISNULL(pd.avg_shipping_days, 0), 'N1')       AS avg_shipping_days,

    -- Market & Web
    pm.top_market,
    ISNULL(pw.page_views, 0)                            AS web_page_views,
    ISNULL(pw.unique_visitors, 0)                       AS web_unique_visitors,

    -- Smart Product Tier
    CASE
        WHEN p.total_revenue > 50000 THEN 'High Performer'
        WHEN p.total_revenue BETWEEN 15000 AND 50000 THEN 'Mid Performer'
        WHEN pd.very_late_deliveries > 10
            AND pd.very_late_deliveries * 100.0 / NULLIF(pd.total_shipments, 0) > 20
            THEN 'Delivery Issue Product'
        WHEN p.total_profit < 0 THEN 'Loss Maker'
        ELSE 'Low Performer'
    END                                                 AS product_tier

FROM product_base p
INNER JOIN gold.dim_products dp ON p.product_id = dp.product_id
LEFT JOIN product_delivery pd ON p.product_id = pd.product_id
LEFT JOIN product_market pm ON p.product_id = pm.product_id
LEFT JOIN product_web pw ON dp.product_name = pw.product_name;
GO

-- =========================================================
-- QUERY THE PRODUCT REPORT
-- =========================================================

-- Summary by Product Tier
SELECT
    product_tier,
    COUNT(*) AS product_count,
    FORMAT(SUM(CAST(REPLACE(REPLACE(total_revenue, ',', ''), ' ', '') AS FLOAT)), 'N2') AS total_tier_revenue,
    FORMAT(AVG(total_orders), 'N1') AS avg_orders,
    FORMAT(AVG(total_customers), 'N1') AS avg_customers
FROM gold.report_products
GROUP BY product_tier
ORDER BY SUM(CAST(REPLACE(REPLACE(total_revenue, ',', ''), ' ', '') AS FLOAT)) DESC;

-- Summary by Category
SELECT
    category_name,
    COUNT(*) AS product_count,
    FORMAT(SUM(total_orders), 'N0') AS total_orders,
    FORMAT(SUM(CAST(REPLACE(REPLACE(total_revenue, ',', ''), ' ', '') AS FLOAT)), 'N2') AS total_revenue
FROM gold.report_products
GROUP BY category_name
ORDER BY SUM(CAST(REPLACE(REPLACE(total_revenue, ',', ''), ' ', '') AS FLOAT)) DESC;

-- Top 20 Revenue Products
SELECT TOP 20
    product_name,
    category_name,
    total_orders,
    total_revenue,
    total_profit,
    profit_margin,
    product_tier,
    web_page_views
FROM gold.report_products
ORDER BY CAST(REPLACE(REPLACE(total_revenue, ',', ''), ' ', '') AS FLOAT) DESC;
GO
