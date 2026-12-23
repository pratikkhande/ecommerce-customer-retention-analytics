# E-Commerce Customer Retention Analytics

**Excel & Power Query · MySQL · Tableau** | 1 December 2010 – 9 December 2011

Which customers should the retailer contact first? Of 1,449 customers who had not purchased in more than 90 days, **65 accounted for £379,442 in historical revenue**. This project identifies that group for a win-back test and examines when first-time buyers return.
**[View Live Interactive Tableau Dashboards](https://public.tableau.com/views/Ecommerce_Customer_Retention_Analytics/ExecutiveOverview?:showVizHome=no&:device=desktop)**
[Open the Tableau workbook](05_Tableau/Ecommerce_Customer_Retention_Analytics.twbx) · [Read the project report](07_Documentation/Ecommerce_Customer_Retention.pdf) · [Explore the SQL](04_SQL_Queries/)

## Executive overview

![Executive dashboard showing revenue trends, purchase behaviour, value tiers and activity](06_Dashboard_Screenshots/01_Executive_Overview.png)

| Metric | Result |
|---|---:|
| Identified purchasing customers | 4,338 |
| Orders from identified customers | 18,532 |
| Sales revenue before recorded cancellations | £8,887,208.89 |
| Average order value | £479.56 |
| Repeat customers (at least two orders) | 2,845 (65.58%) |
| Active customers (purchase within 90 days) | 2,889 (66.60%) |

The repeat customer rate measures how many customers ordered more than once during the observation period. It differs from cohort retention, which measures the share of a starting group that purchased in a specific later month.

## Customer segmentation

![Customer segmentation dashboard showing RFM distribution, revenue and purchase frequency](06_Dashboard_Screenshots/02_Customer_Segmentation.png)

I compared two ways to identify valuable customers. Revenue tiers rank customers by spending alone. Recency, frequency and monetary value (RFM) scoring also considers how recently and how often customers purchased.

- **Platinum:** The top 434 customers by revenue generated 61.45% of sales. Of these, 23 had not purchased in more than 90 days.
- **Champions:** This RFM segment contained 911 customers (21.00%) and generated 63.87% of sales.

The groups can overlap, so their revenue shares should not be added. A high spending rank alone does not establish that a customer is still active.

## Customer retention and risk

![Retention dashboard showing monthly cohorts, second purchases, reactivation priorities and cancellations](06_Dashboard_Screenshots/03_Customer_Retention_and_Risk_Analysis.png)

| Business question | Finding | Proposed action |
|---|---|---|
| Who should receive the first win-back offer? | The 65 highest-priority inactive customers generated £379,442 of the £1.03 million historically spent by inactive customers. | Test personalised outreach against a holdout group. Compare repeat purchases and margin after discounts. |
| When do customers place a second order? | Among repeat buyers, 613 placed their second order after 31–60 days, the largest interval group. | Test a reminder around day 30 for customers who have not reordered. Compare conversion by day 60. |
| Does first-month retention vary by cohort? | 324 of 885 December 2010 customers returned the next month (36.61%), compared with 54 of 284 May 2011 customers (19.01%). | Review seasonal effects and customer mix before attributing the difference to marketing. |

**Interpretation:** Historical spending is not lost revenue or a forecast of recoverable sales. The recommendations are proposed tests, not measured campaign outcomes. Customers first observed near the end of the dataset had less time to return.

## Data and methods

1. **Excel and Power Query:** Reviewed 541,909 source rows, checked missing identifiers and duplicates, standardised fields and separated sales from recorded cancellations. Used pivot tables to validate totals.
2. **MySQL:** Built analytical views for customer orders, revenue tiers, RFM segments, purchase intervals, monthly cohorts and reactivation priorities. Used window functions to rank customers and SQL checks to reconcile dashboard metrics.
3. **Tableau:** Built three linked dashboards with filters and navigation. The screenshots above are static; download the packaged workbook for interactive analysis.

Customer-level sales metrics use 392,692 sales rows with known customer IDs. Recency is measured from the day after the last order in the dataset. Monthly trends and cohort comparisons exclude the incomplete month of December 2011. Cohorts use the first observed purchase, which may not be the customer's first-ever purchase.

## Explore the project

| Folder | Contents |
|---|---|
| [Raw data](01_Raw_Data/) | Original Online Retail workbook |
| [Excel analysis](02_Excel_Analysis/) | Data preparation and exploratory analysis |
| [Cleaned data](03_Cleaned_Data/) | Master, customer, sales and cancellation records |
| [SQL queries](04_SQL_Queries/) | Numbered setup, analysis, export and validation scripts |
| [Tableau](05_Tableau/) | Packaged workbook with three dashboards |
| [Dashboard screenshots](06_Dashboard_Screenshots/) | Full-size PNG previews |
| [Documentation](07_Documentation/) | PDF project report |
| [Tableau data sources](Tableau_Data_Sources/) | Customer, sales, cohort and cancellation extracts |

## Downloads and setup

[Release v1.0.0](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/tag/v1.0.0) includes the following files. Download only what you need.

| File | Size |
|---|---:|
| [Ecommerce_Data_Analysis.xlsx](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/Ecommerce_Data_Analysis.xlsx) | 140.72 MB |
| [ecommerce_cleaned_master.csv](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/ecommerce_cleaned_master.csv) | 107.59 MB |
| [ecommerce_customers.csv](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/ecommerce_customers.csv) | 79.29 MB |
| [ecommerce_sales.csv](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/ecommerce_sales.csv) | 105.36 MB |
| [Tableau_Sales_Ready.csv](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/Tableau_Sales_Ready.csv) | 151.79 MB |

To reproduce the SQL analysis, start with a fresh MySQL 8.0 database environment and the cleaned master CSV. Review the import path and local file permissions in script 01. Run the numbered scripts in order, replacing `<EXPORT_DIR>` in script 03 with a directory allowed by your MySQL server. Scripts 04 and 05 contain dashboard validation queries.

## Source and licence

Daqing Chen (2015). [Online Retail](https://doi.org/10.24432/C5BW33). UCI Machine Learning Repository. The source dataset is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). I cleaned, classified and aggregated the transactions and added customer segments, retention metrics and priority rankings.

**Author:** [Pratik Khande](https://github.com/pratikkhande)
