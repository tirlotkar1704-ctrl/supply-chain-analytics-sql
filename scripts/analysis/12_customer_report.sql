/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 12_customer_report.sql
  Purpose: Comprehensive customer analytics view combining
           spending metrics, order behavior, delivery
           experience, and smart segmentation.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- Drop existing view if present
IF OBJECT_ID('gold.report_customers', 'V') IS NOT NULL
    DROP VIEW gold.report_customers;
GO

CREATE VIEW gold.report_customers AS

WITH customer_base AS (
    -- Core order metrics per customer
    SELECT
        f.customer_id,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        SUM(f.revenue)                          AS total_spending,
        SUM(f.profit)                           AS total_profit,
        SUM(f.quantity)                          AS total_quantity,
        COUNT(DISTINCT f.product_id)            AS distinct_products,
        AVG(f.revenue)                          AS avg_order_value,
        AVG(f.discount_rate)                    AS avg_discount_rate,
        MIN(f.order_date_key)                   AS first_order_date,
        MAX(f.order_date_key)                   AS last_order_date
    FROM gold.fact_orders f
    GROUP BY f.customer_id
),

customer_delivery AS (
    -- Delivery experience per customer
    SELECT
        fo.customer_id,
        COUNT(*) AS total_shipments,
        SUM(CASE WHEN fs.late_delivery_risk = 1 THEN 1 ELSE 0 END) AS late_deliveries,
        SUM(CASE WHEN fs.delivery_timeliness = 'On Time' THEN 1 ELSE 0 END) AS on_time_deliveries,
        SUM(CASE WHEN fs.delivery_timeliness = 'Very Late' THEN 1 ELSE 0 END) AS very_late_deliveries,
        AVG(CAST(fs.actual_shipping_days AS FLOAT)) AS avg_shipping_days
    FROM gold.fact_orders fo
    INNER JOIN gold.fact_shipping fs ON fo.order_item_id = fs.order_item_id
    GROUP BY fo.customer_id
),

customer_payment AS (
    -- Payment type preferences per customer
    SELECT
        customer_id,
        COUNT(DISTINCT payment_type) AS payment_methods_used,
        MAX(CASE WHEN rn_payment = 1 THEN payment_type END) AS preferred_payment
    FROM (
        SELECT
            customer_id,
            payment_type,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY COUNT(*) DESC
            ) AS rn_payment
        FROM gold.fact_orders
        GROUP BY customer_id, payment_type
    ) pt
    GROUP BY customer_id
),

customer_market AS (
    -- Primary market per customer
    SELECT
        customer_id,
        market AS primary_market
    FROM (
        SELECT
            customer_id,
            market,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY COUNT(*) DESC
            ) AS rn
        FROM gold.fact_orders
        GROUP BY customer_id, market
    ) m
    WHERE rn = 1
)

SELECT
    -- Customer Identity
    c.customer_id,
    dc.customer_name,
    dc.customer_segment,
    dc.customer_city,
    dc.customer_state,
    dc.customer_country,

    -- Order Metrics
    c.total_orders,
    c.total_quantity,
    c.distinct_products,
    FORMAT(c.total_spending, 'N2')                      AS total_spending,
    FORMAT(c.total_profit, 'N2')                        AS total_profit,
    FORMAT(c.avg_order_value, 'N2')                     AS avg_order_value,
    FORMAT(c.avg_discount_rate * 100, 'N2') + '%'       AS avg_discount_rate,

    -- Lifecycle Metrics
    c.first_order_date,
    c.last_order_date,
    DATEDIFF(MONTH, c.first_order_date, c.last_order_date) AS lifespan_months,
    DATEDIFF(MONTH, c.last_order_date,
        (SELECT MAX(order_date_key) FROM gold.fact_orders))  AS recency_months,
    CASE
        WHEN DATEDIFF(MONTH, c.first_order_date, c.last_order_date) > 0
        THEN FORMAT(c.total_spending / DATEDIFF(MONTH, c.first_order_date, c.last_order_date), 'N2')
        ELSE FORMAT(c.total_spending, 'N2')
    END                                                 AS avg_monthly_spend,

    -- Delivery Experience
    ISNULL(cd.total_shipments, 0)                       AS total_shipments,
    ISNULL(cd.late_deliveries, 0)                       AS late_deliveries,
    ISNULL(cd.on_time_deliveries, 0)                    AS on_time_deliveries,
    ISNULL(cd.very_late_deliveries, 0)                  AS very_late_deliveries,
    FORMAT(ISNULL(cd.avg_shipping_days, 0), 'N1')       AS avg_shipping_days,
    CASE
        WHEN cd.total_shipments > 0
        THEN FORMAT(cd.late_deliveries * 100.0 / cd.total_shipments, 'N1') + '%'
        ELSE '0.0%'
    END                                                 AS late_delivery_rate,

    -- Payment & Market
    cp.preferred_payment,
    cp.payment_methods_used,
    cm.primary_market,

    -- Smart Segmentation
    CASE
        WHEN c.total_spending > 10000
            AND DATEDIFF(MONTH, c.first_order_date, c.last_order_date) >= 6
            THEN 'VIP'
        WHEN cd.very_late_deliveries > 3
            THEN 'High Delivery Issues'
        WHEN DATEDIFF(MONTH, c.last_order_date,
            (SELECT MAX(order_date_key) FROM gold.fact_orders)) > 12
            THEN 'Churned'
        WHEN DATEDIFF(MONTH, c.last_order_date,
            (SELECT MAX(order_date_key) FROM gold.fact_orders)) BETWEEN 6 AND 12
            THEN 'At Risk'
        WHEN DATEDIFF(MONTH, c.first_order_date, c.last_order_date) <= 3
            AND c.total_orders <= 2
            THEN 'New Customer'
        ELSE 'Regular'
    END                                                 AS customer_tier

FROM customer_base c
INNER JOIN gold.dim_customers dc ON c.customer_id = dc.customer_id
LEFT JOIN customer_delivery cd ON c.customer_id = cd.customer_id
LEFT JOIN customer_payment cp ON c.customer_id = cp.customer_id
LEFT JOIN customer_market cm ON c.customer_id = cm.customer_id;
GO

-- =========================================================
-- QUERY THE CUSTOMER REPORT
-- =========================================================

-- Summary by Customer Tier
SELECT
    customer_tier,
    COUNT(*) AS customer_count,
    FORMAT(AVG(CAST(REPLACE(REPLACE(total_spending, ',', ''), ' ', '') AS FLOAT)), 'N2') AS avg_spending,
    FORMAT(AVG(total_orders), 'N1') AS avg_orders
FROM gold.report_customers
GROUP BY customer_tier
ORDER BY customer_count DESC;

-- Top 20 VIP Customers
SELECT TOP 20
    customer_name,
    customer_segment,
    customer_country,
    total_orders,
    total_spending,
    total_profit,
    lifespan_months,
    late_delivery_rate,
    customer_tier
FROM gold.report_customers
WHERE customer_tier = 'VIP'
ORDER BY CAST(REPLACE(REPLACE(total_spending, ',', ''), ' ', '') AS FLOAT) DESC;
GO
