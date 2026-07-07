/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 01_database_exploration.sql
  Purpose: Explore database structure, schemas, tables,
           columns, and data types across all layers.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. LIST ALL TABLES ACROSS ALL SCHEMAS
-- =========================================================

SELECT
    TABLE_CATALOG   AS database_name,
    TABLE_SCHEMA    AS schema_name,
    TABLE_NAME      AS table_name,
    TABLE_TYPE      AS table_type
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME;

-- =========================================================
-- 2. LIST ALL VIEWS
-- =========================================================

SELECT
    TABLE_SCHEMA    AS schema_name,
    TABLE_NAME      AS view_name
FROM INFORMATION_SCHEMA.VIEWS
ORDER BY TABLE_SCHEMA, TABLE_NAME;

-- =========================================================
-- 3. ROW COUNTS FOR ALL TABLES
-- =========================================================

SELECT
    s.name AS schema_name,
    t.name AS table_name,
    p.rows AS row_count
FROM sys.tables t
INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
INNER JOIN sys.partitions p ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)  -- heap or clustered index
ORDER BY s.name, t.name;

-- =========================================================
-- 4. COLUMN DETAILS FOR GOLD LAYER TABLES
-- =========================================================

-- Fact Orders columns
SELECT
    TABLE_SCHEMA        AS schema_name,
    TABLE_NAME          AS table_name,
    COLUMN_NAME         AS column_name,
    DATA_TYPE           AS data_type,
    CHARACTER_MAXIMUM_LENGTH AS max_length,
    IS_NULLABLE         AS is_nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'gold'
    AND TABLE_NAME = 'fact_orders'
ORDER BY ORDINAL_POSITION;

-- Dimension Customers columns
SELECT
    TABLE_SCHEMA        AS schema_name,
    TABLE_NAME          AS table_name,
    COLUMN_NAME         AS column_name,
    DATA_TYPE           AS data_type,
    CHARACTER_MAXIMUM_LENGTH AS max_length,
    IS_NULLABLE         AS is_nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'gold'
    AND TABLE_NAME = 'dim_customers'
ORDER BY ORDINAL_POSITION;

-- Dimension Products columns
SELECT
    TABLE_SCHEMA        AS schema_name,
    TABLE_NAME          AS table_name,
    COLUMN_NAME         AS column_name,
    DATA_TYPE           AS data_type,
    CHARACTER_MAXIMUM_LENGTH AS max_length,
    IS_NULLABLE         AS is_nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'gold'
    AND TABLE_NAME = 'dim_products'
ORDER BY ORDINAL_POSITION;

-- =========================================================
-- 5. SAMPLE DATA FROM KEY TABLES (TOP 5 ROWS)
-- =========================================================

SELECT TOP 5 * FROM gold.dim_customers;
SELECT TOP 5 * FROM gold.dim_products;
SELECT TOP 5 * FROM gold.dim_geography;
SELECT TOP 5 * FROM gold.dim_date;
SELECT TOP 5 * FROM gold.fact_orders;
SELECT TOP 5 * FROM gold.fact_shipping;
SELECT TOP 5 * FROM gold.fact_access_logs;
