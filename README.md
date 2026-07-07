# DataCo Supply Chain - Data Warehouse and Analysis

## About This Project

This project takes raw supply chain data from DataCo Global and turns it into a structured, queryable data warehouse using SQL Server. The raw CSV files go through a cleaning and transformation pipeline, get organized into a star schema, and are then used for business analysis.

The goal is to answer questions like:
- Which products and categories drive the most revenue and profit?
- Which customers are the most valuable, and which are at risk of leaving?
- How bad is the late delivery problem, and which shipping modes are the worst?
- Are sales growing or declining year over year?
- What does website traffic tell us about product interest?

## Data Sources

The datasets used in this project are too large to host on GitHub. They are sourced from the public **DataCo Smart Supply Chain for Big Data Analysis** dataset. 

You can download the original raw files from [Kaggle](https://www.kaggle.com/datasets/shashwatwork/dataco-smart-supply-chain-for-big-data-analysis) or [Mendeley Data](https://data.mendeley.com/datasets/8gx2fvg2k6/5).

The project uses two datasets:

| File | Row Count | What It Contains |
|------|-----------|-----------------|
| `DataCoSupplyChainDataset.csv` | ~180,519 | Orders, customers, products, shipping, and payment details across global markets |
| `tokenized_access_logs.csv` | ~469,977 | Website page views with product, category, timestamp, and visitor IP |

There is also a `DescriptionDataCoSupplyChain.csv` file that describes all 53 columns in the main dataset.

> ⚠️ **Note for Running the Pipeline:** To execute the SQL scripts successfully, download these files and place them into your local path (e.g., `C:\Users\admin\Downloads\DataCo-SupplyChain-DataWarehouse\`) as specified in the ETL documentation.

## How the Pipeline Works

The data flows through three layers, each with a specific purpose:

```
  CSV Files (raw data)
       |
       v
  BRONZE ---- Load CSVs into SQL Server as-is, no changes
       |
       v
  SILVER ---- Clean up nulls, fix data types, remove duplicates,
       |      split into separate tables (customers, products, orders, etc.)
       v
  GOLD ------ Build final star schema with dimension and fact tables,
              create report views for analysis
```

**Bronze** stores the data exactly as it appears in the CSV files. Nothing is changed.

**Silver** is where the cleanup happens. Dates are converted from text to proper date types. Customers and products are deduplicated into their own tables. Shipping details are separated out. Columns are renamed to something readable.

**Gold** is the final layer. It contains a star schema with four dimension tables and three fact tables. This is what the analysis scripts query against. Three report views are also created here for customer, product, and shipping analysis.

## Project Structure

```
DataCo-SupplyChain-DataWarehouse/
|
|-- DataCoSupplyChainDataset.csv
|-- tokenized_access_logs.csv
|-- DescriptionDataCoSupplyChain.csv
|
|-- scripts/
|   |-- etl/
|   |   |-- 01_init_database.sql
|   |   |-- 02_bronze_layer.sql
|   |   |-- 03_silver_layer.sql
|   |   |-- 04_gold_layer.sql
|   |
|   |-- analysis/
|       |-- 01_database_exploration.sql
|       |-- 02_date_range_exploration.sql
|       |-- 03_dimensions_exploration.sql
|       |-- 04_measures_exploration.sql
|       |-- 05_magnitude_analysis.sql
|       |-- 06_ranking_analysis.sql
|       |-- 07_part_to_whole_analysis.sql
|       |-- 08_change_over_time_analysis.sql
|       |-- 09_cumulative_analysis.sql
|       |-- 10_performance_analysis.sql
|       |-- 11_data_segmentation.sql
|       |-- 12_customer_report.sql
|       |-- 13_product_report.sql
|       |-- 14_shipping_delivery_report.sql
```

## Database Schema (Gold Layer)

### Dimension Tables

| Table | Description |
|-------|-------------|
| `gold.dim_customers` | Customer name, segment, city, state, country |
| `gold.dim_products` | Product name, category, department, price, status |
| `gold.dim_geography` | Order destination city, state, country, region, market, coordinates |
| `gold.dim_date` | Calendar table with year, month, quarter, day of week, weekend flag |

### Fact Tables

| Table | Grain | Key Measures |
|-------|-------|-------------|
| `gold.fact_orders` | One row per order line item | Revenue, profit, quantity, discount, unit price |
| `gold.fact_shipping` | One row per shipped item | Actual vs scheduled days, delay, delivery status, shipping mode |
| `gold.fact_access_logs` | One row per page view | Product viewed, category, hour, visitor IP |

### Report Views

| View | Purpose |
|------|---------|
| `gold.report_customers` | Spending, order frequency, delivery experience, lifecycle stage, customer tier (VIP / Regular / New / Churned / At Risk) |
| `gold.report_products` | Revenue, profit margin, delivery impact, web traffic, product tier (High / Mid / Low Performer / Loss Maker) |
| `gold.report_shipping` | Delay severity, on-time rate, shipping mode comparison, market and category breakdown |

## What the Analysis Scripts Cover

| Script | What It Does |
|--------|-------------|
| 01 - Database Exploration | Lists all tables, columns, data types, and sample rows |
| 02 - Date Range | Finds the time span of the data and order counts by year/month |
| 03 - Dimensions | Shows unique values for segments, categories, markets, statuses |
| 04 - Measures | Calculates total revenue, profit, orders, customers, average order value, late delivery rate |
| 05 - Magnitude | Groups revenue and orders by market, segment, category, country, payment type |
| 06 - Ranking | Top and bottom products, customers, categories, countries by revenue and profit |
| 07 - Part to Whole | What percentage each category, market, segment, or product contributes to the total |
| 08 - Change Over Time | Monthly, quarterly, yearly trends in revenue, orders, customers, and late deliveries |
| 09 - Cumulative | Running totals and 3-month moving averages for revenue, profit, orders, and traffic |
| 10 - Performance | Year-over-year comparisons, above/below average benchmarking by category and market |
| 11 - Segmentation | Classifies customers (VIP/Regular/New/Inactive), products (High/Mid/Low), orders (Small/Medium/Large/Bulk) |
| 12 - Customer Report | Creates a view with spending, order history, delivery experience, and smart segmentation per customer |
| 13 - Product Report | Creates a view with sales metrics, profit margin, delivery impact, and web traffic per product |
| 14 - Shipping Report | Creates a view with delay severity, mode performance, and regional delivery patterns |

## SQL Techniques Used

- Common Table Expressions (WITH clauses) for multi-step calculations
- Window functions: RANK, DENSE_RANK, LAG, SUM OVER, AVG OVER
- Running totals and moving averages
- Year-over-year and month-over-month comparisons
- CASE WHEN logic for segmentation and classification
- Percentage contribution using window function totals
- Star schema design with dimension and fact tables
- Views for reusable report layers
- BULK INSERT for CSV loading

## Requirements

- **SQL Server 2016 or later** (Express edition is free and works fine)
- **SQL Server Management Studio (SSMS)** to run the scripts
- **Windows** machine (the BULK INSERT paths use Windows file paths)

## How to Run

1. Install SQL Server Express if not already installed
2. Open SSMS and connect to your SQL Server instance
3. Open and run the ETL scripts in this order:
   - `scripts/etl/01_init_database.sql` -- creates the database and schemas
   - `scripts/etl/02_bronze_layer.sql` -- loads the CSV files into raw tables
   - `scripts/etl/03_silver_layer.sql` -- cleans and splits data into normalized tables
   - `scripts/etl/04_gold_layer.sql` -- builds the star schema and report views
4. Run any script from `scripts/analysis/` to start querying

**Note:** The file paths in `02_bronze_layer.sql` point to `C:\Users\admin\Downloads\DataCo-SupplyChain-DataWarehouse\`. If your files are in a different location, update the paths in that script before running it.
