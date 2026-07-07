/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 03_dimensions_exploration.sql
  Purpose: Explore unique values and distributions within
           dimension tables to understand data diversity.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. CUSTOMER SEGMENTS
-- =========================================================

SELECT DISTINCT customer_segment
FROM gold.dim_customers
ORDER BY customer_segment;

-- =========================================================
-- 2. CUSTOMER COUNTRIES (TOP 20)
-- =========================================================

SELECT
    customer_country,
    COUNT(*) AS customer_count
FROM gold.dim_customers
GROUP BY customer_country
ORDER BY customer_count DESC;

-- =========================================================
-- 3. PRODUCT CATEGORIES
-- =========================================================

SELECT DISTINCT category_name
FROM gold.dim_products
ORDER BY category_name;

-- =========================================================
-- 4. PRODUCT DEPARTMENTS
-- =========================================================

SELECT DISTINCT department_name
FROM gold.dim_products
WHERE department_name IS NOT NULL
ORDER BY department_name;

-- =========================================================
-- 5. PRODUCT STATUS DISTRIBUTION
-- =========================================================

SELECT
    product_status,
    COUNT(*) AS product_count
FROM gold.dim_products
GROUP BY product_status;

-- =========================================================
-- 6. MARKETS (GEOGRAPHIC REGIONS)
-- =========================================================

SELECT DISTINCT market, COUNT(*) AS location_count
FROM gold.dim_geography
GROUP BY market
ORDER BY location_count DESC;

-- =========================================================
-- 7. ORDER REGIONS
-- =========================================================

SELECT DISTINCT
    order_region,
    COUNT(*) AS location_count
FROM gold.dim_geography
GROUP BY order_region
ORDER BY location_count DESC;

-- =========================================================
-- 8. UNIQUE COUNTRIES IN GEOGRAPHY DIMENSION
-- =========================================================

SELECT DISTINCT order_country
FROM gold.dim_geography
ORDER BY order_country;

-- =========================================================
-- 9. ORDER STATUSES
-- =========================================================

SELECT DISTINCT order_status, COUNT(*) AS order_count
FROM gold.fact_orders
GROUP BY order_status
ORDER BY order_count DESC;

-- =========================================================
-- 10. PAYMENT TYPES
-- =========================================================

SELECT DISTINCT payment_type, COUNT(*) AS order_count
FROM gold.fact_orders
GROUP BY payment_type
ORDER BY order_count DESC;

-- =========================================================
-- 11. SHIPPING MODES
-- =========================================================

SELECT DISTINCT shipping_mode, COUNT(*) AS shipment_count
FROM gold.fact_shipping
GROUP BY shipping_mode
ORDER BY shipment_count DESC;

-- =========================================================
-- 12. DELIVERY STATUSES
-- =========================================================

SELECT DISTINCT delivery_status, COUNT(*) AS shipment_count
FROM gold.fact_shipping
GROUP BY delivery_status
ORDER BY shipment_count DESC;
