/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 02_bronze_layer.sql
  Purpose: Bronze Layer - Ingest raw data from CSV files
           into staging tables with no transformations.
           Data is loaded as-is from source.
=============================================================
*/

USE DataCoSupplyChainDW;
GO

-- =========================================================
-- 1. DROP EXISTING BRONZE TABLES (for re-runnability)
-- =========================================================

IF OBJECT_ID('bronze.supply_chain_data', 'U') IS NOT NULL
    DROP TABLE bronze.supply_chain_data;
GO

IF OBJECT_ID('bronze.access_logs', 'U') IS NOT NULL
    DROP TABLE bronze.access_logs;
GO

-- =========================================================
-- 2. CREATE BRONZE TABLES
-- =========================================================

-- Raw supply chain orders data (53 columns from source CSV)
CREATE TABLE bronze.supply_chain_data (
    [Type]                          NVARCHAR(50),
    [Days for shipping (real)]      INT,
    [Days for shipment (scheduled)] INT,
    [Benefit per order]             FLOAT,
    [Sales per customer]            FLOAT,
    [Delivery Status]               NVARCHAR(50),
    [Late_delivery_risk]            INT,
    [Category Id]                   INT,
    [Category Name]                 NVARCHAR(100),
    [Customer City]                 NVARCHAR(100),
    [Customer Country]              NVARCHAR(100),
    [Customer Email]                NVARCHAR(200),
    [Customer Fname]                NVARCHAR(100),
    [Customer Id]                   INT,
    [Customer Lname]                NVARCHAR(100),
    [Customer Password]             NVARCHAR(200),
    [Customer Segment]              NVARCHAR(50),
    [Customer State]                NVARCHAR(100),
    [Customer Street]               NVARCHAR(200),
    [Customer Zipcode]              NVARCHAR(20),
    [Department Id]                 INT,
    [Department Name]               NVARCHAR(100),
    [Latitude]                      FLOAT,
    [Longitude]                     FLOAT,
    [Market]                        NVARCHAR(50),
    [Order City]                    NVARCHAR(100),
    [Order Country]                 NVARCHAR(100),
    [Order Customer Id]             INT,
    [order date (DateOrders)]       NVARCHAR(50),
    [Order Id]                      INT,
    [Order Item Cardprod Id]        INT,
    [Order Item Discount]           FLOAT,
    [Order Item Discount Rate]      FLOAT,
    [Order Item Id]                 INT,
    [Order Item Product Price]      FLOAT,
    [Order Item Profit Ratio]       FLOAT,
    [Order Item Quantity]           INT,
    [Sales]                         FLOAT,
    [Order Item Total]              FLOAT,
    [Order Profit Per Order]        FLOAT,
    [Order Region]                  NVARCHAR(100),
    [Order State]                   NVARCHAR(100),
    [Order Status]                  NVARCHAR(50),
    [Order Zipcode]                 NVARCHAR(20),
    [Product Card Id]               INT,
    [Product Category Id]           INT,
    [Product Description]           NVARCHAR(MAX),
    [Product Image]                 NVARCHAR(500),
    [Product Name]                  NVARCHAR(200),
    [Product Price]                 FLOAT,
    [Product Status]                INT,
    [shipping date (DateOrders)]    NVARCHAR(50),
    [Shipping Mode]                 NVARCHAR(50)
);
GO

-- Raw website access logs
CREATE TABLE bronze.access_logs (
    [Product]                       NVARCHAR(200),
    [Category]                      NVARCHAR(100),
    [Date]                          NVARCHAR(50),
    [Month]                         NVARCHAR(20),
    [Hour]                          INT,
    [Department]                    NVARCHAR(100),
    [ip]                            NVARCHAR(50),
    [url]                           NVARCHAR(500)
);
GO

-- =========================================================
-- 3. BULK INSERT DATA FROM CSV FILES
-- =========================================================
-- NOTE: Update the file paths below to match your local setup.
--       Ensure SQL Server has read access to the file location.

BULK INSERT bronze.supply_chain_data
FROM "C:\Users\HP\Downloads\DataCo-SupplyChain-DataWarehouse\DataCoSupplyChainDataset.csv"
WITH (
    FIRSTROW = 2,              -- Skip header row
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '\n',
    CODEPAGE = '1252',         -- Windows Latin-1 encoding (file is ISO-8859-1)
    TABLOCK,
    MAXERRORS = 100
);
GO

BULK INSERT bronze.access_logs
FROM "C:\Users\HP\Downloads\DataCo-SupplyChain-DataWarehouse\tokenized_access_logs.csv"
WITH (
    FIRSTROW = 2,              -- Skip header row
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '\n',
    CODEPAGE = '65001',        -- UTF-8 encoding
    TABLOCK,
    MAXERRORS = 100
);
GO

-- =========================================================
-- 4. VERIFY ROW COUNTS
-- =========================================================

SELECT 'bronze.supply_chain_data' AS table_name, COUNT(*) AS row_count
FROM bronze.supply_chain_data
UNION ALL
SELECT 'bronze.access_logs', COUNT(*)
FROM bronze.access_logs;
GO

PRINT '>> Bronze layer loaded successfully.';
GO