/*
=============================================================
  DataCo Supply Chain Data Warehouse
  Script: 01_init_database.sql
  Purpose: Initialize database, create schemas for
           Bronze-Silver-Gold medallion architecture
=============================================================
*/

-- Create the data warehouse database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'DataCoSupplyChainDW')
BEGIN
    CREATE DATABASE DataCoSupplyChainDW;
END;
GO

USE DataCoSupplyChainDW;
GO

-- Create schemas for medallion architecture layers

-- Bronze: Raw data as-is from source CSV files
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'bronze')
    EXEC('CREATE SCHEMA bronze');
GO

-- Silver: Cleaned, deduplicated, standardized data
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'silver')
    EXEC('CREATE SCHEMA silver');
GO

-- Gold: Business-ready star schema (dimensions + facts)
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'gold')
    EXEC('CREATE SCHEMA gold');
GO

PRINT '>> Database [DataCoSupplyChainDW] and schemas [bronze], [silver], [gold] created successfully.';
GO
