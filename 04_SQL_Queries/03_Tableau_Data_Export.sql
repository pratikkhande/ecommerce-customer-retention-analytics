-- Before exporting, run SHOW VARIABLES LIKE "secure_file_priv";
-- Replace both <EXPORT_DIR> tokens with an allowed absolute server directory (no trailing slash).
-- NULL disables server exports. An empty value imposes no directory restriction.
-- Requires FILE privilege, server write access and new output filenames.
-- Step 8.1.3: Export Tableau Sales Data

SELECT *
FROM ecommerce_customer_retention.vw_tableau_sales;

-- Step 8.1.5: Export Tableau Customer Data

SELECT *
FROM ecommerce_customer_retention.vw_tableau_customers;

-- Step 8.1.6: Export Tableau Cohort Retention Data

SELECT *
FROM ecommerce_customer_retention.vw_tableau_cohorts;

-- Step 8.1.7: Export Tableau Cancellation Data

SELECT *
FROM ecommerce_customer_retention.vw_tableau_cancellations;

-- Step 8.2.7: Check Special Characters in Product Descriptions

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE
        WHEN Description LIKE '%"%'
        THEN 1 ELSE 0
    END) AS Double_Quotes,

    SUM(CASE
        WHEN Description LIKE '%,%'
        THEN 1 ELSE 0
    END) AS Commas,

    SUM(CASE
        WHEN Description LIKE CONCAT('%', CHAR(10), '%')
        THEN 1 ELSE 0
    END) AS Line_Feeds,

    SUM(CASE
        WHEN Description LIKE CONCAT('%', CHAR(13), '%')
        THEN 1 ELSE 0
    END) AS Carriage_Returns,

    SUM(CASE
        WHEN Description LIKE CONCAT('%', CHAR(9), '%')
        THEN 1 ELSE 0
    END) AS Tab_Characters

FROM ecommerce_customer_retention.vw_tableau_sales;

-- Step 8.2.8: Inspect Product Descriptions Containing Double Quotes

SELECT DISTINCT
    StockCode,
    Description

FROM ecommerce_customer_retention.vw_tableau_sales

WHERE Description LIKE '%"%'

ORDER BY StockCode

LIMIT 20;

-- Step 8.2.10: Check MySQL Secure File Export Directory

SHOW VARIABLES LIKE 'secure_file_priv';

-- Step 8.2.11: Export Tableau-Compatible Sales CSV
-- Preserve embedded quotation marks using CSV-standard escaping

SELECT *
INTO OUTFILE
'<EXPORT_DIR>/Tableau_Sales_Corrected.csv'
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
FROM ecommerce_customer_retention.vw_tableau_sales;

-- Step 8.2.25: Identify Non-Numeric Invoice Numbers

SELECT
    InvoiceNo,
    COUNT(*) AS Transaction_Count,
    ROUND(SUM(Transaction_Amount), 2) AS Total_Revenue

FROM ecommerce_customer_retention.vw_tableau_sales

WHERE InvoiceNo REGEXP '[^0-9]'

GROUP BY InvoiceNo

ORDER BY InvoiceNo;

-- Step 8.5.1.2: Check special characters in cancellation descriptions

SELECT
    COUNT(*) AS Total_Records,
    SUM(Description LIKE '%"%') AS Double_Quotes,
    SUM(Description LIKE '%,%') AS Commas,
    SUM(Description LIKE '%\n%') AS New_Lines,
    SUM(Description LIKE '%\r%') AS Carriage_Returns,
    SUM(Description LIKE '%\t%') AS Tabs
FROM ecommerce_customer_retention.vw_tableau_cancellations;

-- Step 8.5.1.3: Export cancellation data in tab-separated format

SELECT *
INTO OUTFILE
'<EXPORT_DIR>/Tableau_Cancellations_Corrected.tsv'
CHARACTER SET utf8mb4
FIELDS TERMINATED BY '\t'
ESCAPED BY '\\'
LINES TERMINATED BY '\r\n'
FROM ecommerce_customer_retention.vw_tableau_cancellations;