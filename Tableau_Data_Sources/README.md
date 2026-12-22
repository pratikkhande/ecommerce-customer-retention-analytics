# Tableau Data Sources

This folder contains the analytical datasets prepared using
MySQL for developing interactive Tableau dashboards.

These datasets support customer segmentation, purchasing
behaviour analysis, cohort retention, customer risk assessment
and cancellation analysis.

## Tools Used

- MySQL
- Tableau
- Microsoft Excel

## Dataset Overview

| Dataset | Description | File Size |
|---|---|---:|
| Tableau Customers | Customer-level metrics, RFM segmentation and reactivation priorities | 1.77 MB |
| Tableau Sales | Sales transactions, revenue and geographical analysis | 151.79 MB |
| Tableau Cohorts | Customer cohort and retention analysis | 17.6 KB |
| Tableau Cancellations | Cancellation transactions and cancellation value analysis | 2.25 MB |

## Download Datasets

The sales dataset is hosted through GitHub Releases due
to its file size. The remaining datasets are stored directly
in this repository.

| Dataset | Access Link |
|---|---|
| Tableau Customers | [View CSV](./Tableau_Customers.csv) |
| Tableau Sales | [Download CSV](https://github.com/pratikkhande/ecommerce-customer-retention-analytics/releases/download/v1.0.0/Tableau_Sales_Ready.csv) |
| Tableau Cohorts | [View CSV](./Tableau_Cohorts.csv) |
| Tableau Cancellations | [View TXT](./Tableau_Cancellations_Ready.txt) |

## Data Preparation

- MySQL analytical views
- Customer-level aggregation
- Recency, Frequency and Monetary (RFM) scoring
- Customer value segmentation
- Cohort retention calculations
- Customer risk classification
- Customer reactivation prioritisation
- Cancellation analysis
- Dashboard KPI validation

## Dashboard Coverage

### 1. Executive Overview

- Customer performance KPIs
- Monthly customer revenue trends
- Customer purchase behaviour
- Revenue contribution by customer value segment
- Customer activity status

### 2. Customer Segmentation

- RFM customer distribution
- RFM revenue contribution
- Recency and frequency analysis
- Customer segment performance

### 3. Customer Retention & Risk Analysis

- Customer inactivity metrics
- Historical revenue from inactive customers
- Customer cohort retention
- Time to second purchase
- Customer reactivation priorities
- Monthly cancellation value trends

## Data Source and Attribution

Original dataset: Online Retail by Daqing Chen (2015),
UCI Machine Learning Repository.

- [Original Dataset](https://archive.ics.uci.edu/dataset/352/online+retail)
- [License: CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

The original dataset has been cleaned, transformed,
aggregated and enriched with calculated business metrics
for analytical and visualisation purposes.

## Related Resources

- [Excel Analysis](../02_Excel_Analysis/)
- [Cleaned Datasets](../03_Cleaned_Data/)
- [SQL Queries](../04_SQL_Queries/)
- [Tableau Workbook](../05_Tableau/)
- [Dashboard Screenshots](../06_Dashboard_Screenshots/)
- [Project Documentation](../07_Documentation/)
- [Back to Main Project](../)
