# Olist E-Commerce Data Analysis | SQL Server

## Project Overview

An end-to-end SQL data analytics project using the Brazilian Olist E-Commerce dataset to analyze sales performance, customer behavior, payment trends, delivery efficiency, and customer satisfaction.

## Tools & Technologies

- Microsoft SQL Server
- SQL Server Management Studio (SSMS)
- Advanced SQL
- GitHub

## Dataset Overview

- 9 relational tables
- 99,441 orders
- 96,096 unique customers
- 112,650 order items
- 32,951 products
- 3,095 sellers
- 27 customer states

Dataset: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## Key Business KPIs

| Metric | Value |
|---|---:|
| Total Orders | 99,441 |
| Delivered Orders | 96,478 |
| Delivered Product Sales | R$ 13.22 Million |
| Recorded Payment Value | R$ 16.01 Million |
| Average Order Value (Excluding Freight) | R$ 137.04 |
| Delivery Rate | 97.02% |
| Cancellation Rate | 0.63% |
| On-Time Delivery Rate | 93.23% |
| Average Review Score | 4.09 / 5 |
| Repeat Customer Rate | 3.12% |
| Jan-Aug YoY Sales Growth | 141.13% |

## Project Workflow

1. Database Setup
2. Data Validation
3. Data Cleaning and Transformation
4. Business KPI Analysis
5. Advanced SQL Analysis

## SQL Concepts Applied

- Joins and Anti-Joins
- Common Table Expressions (CTEs)
- Window Functions
- Aggregate Functions
- CASE WHEN
- Views
- Subqueries
- UNION ALL
- Data Type Conversion
- NULL Handling
- Referential Integrity Validation
- Ranking and Running Totals
- MoM and YoY Growth Analysis
- Pareto Analysis
- RFM Customer Segmentation

## Key Business Insights

- Sales increased by 141.13% during January-August 2018 compared with the same period in 2017.
- The top 18 of 74 product categories contributed 81.29% of delivered product sales.
- Health and Beauty was the highest-selling product category.
- Credit cards contributed 78.34% of recorded payment value.
- On-time deliveries received an average review score of 4.29, compared with 2.27 for late deliveries.
- Only 3.12% of customers placed multiple orders.
- Inactive customers accounted for 42% of historical delivered product sales.

## Business Recommendations

- Improve customer retention through targeted campaigns.
- Prioritize high-performing product categories.
- Reduce delivery delays to improve customer satisfaction.
- Develop reactivation campaigns for inactive customers.
- Improve product category data quality.

## Repository Structure

- 01_Database_Setup.sql
- 02_Data_Validation.sql
- 03_Data_Cleaning.sql
- 04_Business_KPI_Analysis.sql
- 05_Advanced_SQL_Analysis.sql

## Reproduce the Analysis

1. Download the nine CSV files from the linked Kaggle dataset.
2. Run the database creation and USE statements at the start of `01_Database_Setup.sql`.
3. Import all nine CSVs into `Olist_Ecommerce_DB` with the SQL Server import wizard under the original CSV base names (without .csv), in the dbo schema. Use Unicode text for Portuguese text and preserve ZIP code prefixes as strings. Use datetime2 for timestamps.
4. Run the table-renaming statements in `01_Database_Setup.sql` once, after import.
5. Execute scripts 02 through 05 in numerical order. Script 03 creates the cleaned views required by scripts 04 and 05.

The raw dataset is not included in this repository. The source CSVs and the initial import are prerequisites.

## SQL Results and Screenshots

| Analysis | Result |
|---|---|
| Business KPIs | [View screenshot](Screenshots/01_Business_KPIs.png) |
| Payment Analysis | [View screenshot](Screenshots/02_Payment_Analysis.png) |
| Monthly Sales and MoM Growth | [View screenshot](Screenshots/03_Monthly_Sales.png) |
| Category Ranking and Pareto | [View screenshot](Screenshots/04_Category_Analysis.png) |
| Delivery and Review Analysis | [View screenshot](Screenshots/05_Delivery_Analysis.png) |
| Customer Segmentation | [View screenshot](Screenshots/06_Customer_Segmentation.png) |

See [Business Insights & Recommendations](Business_Insights.md) for the full findings.

## Analytical Notes

- Sales metrics are based on delivered orders.
- Product sales exclude freight charges.
- Payment metrics include recorded payments across order statuses.
- On-time delivery calculations exclude eight delivered orders with missing delivery dates.
- Original source records are preserved through SQL views.
- RFM segments use delivered orders, a reference date one day after the last delivered-order purchase date, illustrative thresholds of 90/180 days, two orders and R$ 500 in product spending.
- Early low-volume months and the incomplete final year should be interpreted with caution.
- Product sales represent merchandise value and do not measure Olist's net revenue or profit.

## Author

Amardeep

Data Analytics | SQL | Power BI | Advanced Excel
