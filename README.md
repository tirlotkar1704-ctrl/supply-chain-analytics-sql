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

> ⚠️ **Note for Running the Pipeline:** To execute the SQL scripts successfully, download these files and place them in a local folder, then update the two `BULK INSERT` paths in `scripts/etl/02_bronze_layer.sql` to match. The paths currently committed in that script point to `C:\Users\HP\Downloads\DataCo-SupplyChain-DataWarehouse\`.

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
  GOLD ------ Build final star schema with dimension and fact tables
```

**Bronze** stores the data exactly as it appears in the CSV files. Nothing is changed.

**Silver** is where the cleanup happens. Dates are converted from text to proper date types. Customers, products, orders and departments are deduplicated into their own tables. Shipping details are separated out. Columns are renamed to something readable. Primary keys and indexes are added at the end.

**Gold** is the final layer. It contains a star schema with four dimension tables and three fact tables. This is what the analysis scripts query against.

The three `gold.report_*` views are **not** built by the ETL — they are created by analysis scripts 12, 13, and 14, which each define a view and then query it.

## Project Structure

The CSV files are not part of this repository (see [Data Sources](#data-sources)) — download them separately and point the `BULK INSERT` statements at wherever you put them.

```
supply-chain-analytics-sql/
|
|-- README.md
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

Everything lives in a single database, `DataCoSupplyChainDW`, across the `bronze`, `silver`, and `gold` schemas.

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
| `gold.fact_shipping` | One row per order line item (every line, not just delivered ones) | Actual vs scheduled days, delay, delivery status, shipping mode |
| `gold.fact_access_logs` | One row per page view | Product viewed, category, hour, visitor IP |

### Report Views

These are created by analysis scripts 12-14, not by the ETL.

| View | Created by | Grain | Purpose |
|------|-----------|-------|---------|
| `gold.report_customers` | `12_customer_report.sql` | One row per customer | Spending, order frequency, payment preference, delivery experience, lifecycle metrics, customer tier (VIP / High Delivery Issues / Churned / At Risk / New Customer / Regular) |
| `gold.report_products` | `13_product_report.sql` | One row per product | Revenue, profit margin, delivery impact, web traffic, product tier (High / Mid / Low Performer / Delivery Issue Product / Loss Maker) |
| `gold.report_shipping` | `14_shipping_delivery_report.sql` | One row per order line item | Shipment detail enriched with customer, product, market and revenue, plus a `delay_severity` bucket. The on-time rate, shipping-mode comparison, and market/category breakdowns are standalone queries in the same script, not columns on the view. |

## What the Analysis Scripts Cover

| Script | What It Does |
|--------|-------------|
| 01 - Database Exploration | Lists all tables and views, row counts, sample rows, and column details for `fact_orders`, `dim_customers`, `dim_products` |
| 02 - Date Range | Finds the time span of the data and order counts by year/month |
| 03 - Dimensions | Shows unique values for segments, categories, departments, markets, regions, order/delivery statuses, payment types, shipping modes |
| 04 - Measures | Calculates total revenue, profit, orders, customers, average order value, late delivery rate, and web traffic KPIs |
| 05 - Magnitude | Groups revenue and orders by market, segment, category, department, country, payment type, order status, shipping mode, and web traffic by category/hour |
| 06 - Ranking | Top and bottom products and customers by revenue; full category ranking; top countries and most-viewed products |
| 07 - Part to Whole | What percentage each category, market, segment, product, shipping mode, delivery status, or payment type contributes to the total |
| 08 - Change Over Time | Monthly, quarterly, yearly trends in revenue, orders, customers, and late deliveries, plus day-of-week and weekend/weekday splits |
| 09 - Cumulative | Running totals for revenue, profit, orders, late deliveries, and traffic, with 3-month moving averages on revenue, profit, and traffic |
| 10 - Performance | Year-over-year and month-over-month comparisons, above/below average benchmarking by category and market, shipping mode ratings |
| 11 - Segmentation | Classifies customers (VIP/Regular/New/Inactive), products (High/Mid/Low), orders (Small/Medium/Large/Bulk), countries by revenue tier, shipping modes by risk, and line items by discount band |
| 12 - Customer Report | Creates a view with spending, order history, delivery experience, and smart segmentation per customer |
| 13 - Product Report | Creates a view with sales metrics, profit margin, delivery impact, and web traffic per product |
| 14 - Shipping Report | Creates a view with delay severity, mode performance, and regional delivery patterns |

## SQL Techniques Used

- Common Table Expressions (WITH clauses) for multi-step calculations
- Recursive CTE to generate the calendar dimension
- Window functions: ROW_NUMBER, RANK, DENSE_RANK, LAG, SUM OVER, AVG OVER
- Running totals and moving averages
- Year-over-year and month-over-month comparisons
- CASE WHEN logic for segmentation and classification
- Percentage contribution using window function totals
- Star schema design with dimension and fact tables
- Views for reusable report layers
- BULK INSERT for CSV loading

## Requirements

- **SQL Server 2017 or later** (Express edition is free and works fine) -- the silver layer uses the single-argument `TRIM()` function, which was introduced in 2017
- **SQL Server Management Studio (SSMS)** to run the scripts
- **Windows** machine (the BULK INSERT paths use Windows file paths)

## How to Run

1. Install SQL Server Express if not already installed
2. Download the two CSV files (see [Data Sources](#data-sources)) to a local folder
3. Open SSMS and connect to your SQL Server instance
4. Open and run the ETL scripts in this order:
   - `scripts/etl/01_init_database.sql` -- creates the `DataCoSupplyChainDW` database and the bronze/silver/gold schemas
   - `scripts/etl/02_bronze_layer.sql` -- loads the CSV files into raw tables (**edit the two file paths first**)
   - `scripts/etl/03_silver_layer.sql` -- cleans and splits data into normalized tables
   - `scripts/etl/04_gold_layer.sql` -- builds the star schema (4 dimensions, 3 facts)
5. Run any script from `scripts/analysis/` to start querying. Scripts 01-11 query the gold tables directly; scripts 12-14 each create a `gold.report_*` view and then query it, so run them if you want those views to exist.

**Note:** The `BULK INSERT` paths in `02_bronze_layer.sql` point to `C:\Users\HP\Downloads\DataCo-SupplyChain-DataWarehouse\`. Update both of them to your own location before running that script. SQL Server's service account also needs read access to that folder -- `BULK INSERT` reads the file server-side, not from your client machine.
