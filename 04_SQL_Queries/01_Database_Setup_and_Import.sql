-- Use a fresh schema. Adjust the CSV path below for your client computer.
-- LOCAL requires both client and server support. Use only a trusted server.
-- Ask the administrator if disabled; this script does not change server settings.
CREATE DATABASE IF NOT EXISTS ecommerce_customer_retention
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE ecommerce_customer_retention;

SELECT DATABASE() AS Current_Database;

-- Step 6.3: Create staging table

USE ecommerce_customer_retention;

CREATE TABLE ecommerce_staging (
    InvoiceNo TEXT,
    StockCode TEXT,
    Description TEXT,
    Quantity TEXT,
    InvoiceDate TEXT,
    UnitPrice TEXT,
    CustomerID TEXT,
    Country TEXT,
    Customer_Status TEXT,
    Transaction_Status TEXT,
    Quantity_Status TEXT,
    Price_Status TEXT,
    Purchase_Status TEXT,
    Transaction_Amount TEXT,
    Order_Date TEXT,
    Order_Year TEXT,
    Month_Number TEXT,
    Month_Name TEXT,
    Month_Year TEXT,
    Year_Month_Number TEXT,
    Day_Name TEXT,
    Day_Number TEXT,
    Order_Hour TEXT,
    Day_Type TEXT
);

DESCRIBE ecommerce_staging;

-- Step 6.4.1: Check Local File Import Configuration

SHOW GLOBAL VARIABLES LIKE 'local_infile';

-- Step 6.4.2: Enable Local File Import

-- SET GLOBAL local_infile = ON;

-- Step 6.4.3: Verify Local File Import Configuration

SHOW GLOBAL VARIABLES LIKE 'local_infile';

-- Step 6.4.5: Import Master CSV into Staging Table

USE ecommerce_customer_retention;

LOAD DATA LOCAL INFILE
'D:/Ecommerce_Customer_Retention_Analytics/03_Cleaned_Data/ecommerce_cleaned_master.csv'
INTO TABLE ecommerce_staging
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- Step 6.4.6: Validate Imported Record Count

SELECT COUNT(*) AS Total_Imported_Records
FROM ecommerce_staging;

-- Step 6.4.7: Validate Imported Data Structure

SELECT *
FROM ecommerce_staging
LIMIT 10;

-- Step 6.4.8: Validate Imported Engineered Columns

SELECT
    Transaction_Amount,
    Order_Date,
    Order_Year,
    Month_Number,
    Month_Name,
    Month_Year,
    Year_Month_Number,
    Day_Name,
    Day_Number,
    Order_Hour,
    Day_Type
FROM ecommerce_staging
LIMIT 5;

-- Step 6.4.9A: Disable Local File Import

-- SET GLOBAL local_infile = OFF;

-- Step 6.4.9B: Verify Restored Security Configuration

SHOW GLOBAL VARIABLES LIKE 'local_infile';

-- Step 6.5.1: Validate Numeric Values Before Conversion

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN Quantity IS NULL
        OR Quantity NOT REGEXP '^-?[0-9]+$'
        THEN 1 ELSE 0 END) AS Invalid_Quantity,

    SUM(CASE WHEN UnitPrice IS NULL
        OR UnitPrice NOT REGEXP '^-?[0-9]+([.][0-9]+)?$'
        THEN 1 ELSE 0 END) AS Invalid_UnitPrice,

    SUM(CASE WHEN Transaction_Amount IS NULL
        OR Transaction_Amount NOT REGEXP '^-?[0-9]+([.][0-9]+)?$'
        THEN 1 ELSE 0 END) AS Invalid_Transaction_Amount

FROM ecommerce_staging;

-- Step 6.5.2.1: Validate Date and Time Formats

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN InvoiceDate IS NULL
        OR InvoiceDate NOT REGEXP
        '^[0-9]{2}-[0-9]{2}-[0-9]{4} [0-9]{2}:[0-9]{2}$'
        THEN 1 ELSE 0 END) AS Invalid_InvoiceDate_Format,

    SUM(CASE WHEN Order_Date IS NULL
        OR Order_Date NOT REGEXP
        '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
        THEN 1 ELSE 0 END) AS Invalid_Order_Date_Format

FROM ecommerce_staging;

-- Step 6.5.2.2: Validate Date and Time Conversion

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN
        STR_TO_DATE(InvoiceDate, '%d-%m-%Y %H:%i') IS NULL
        THEN 1 ELSE 0 END) AS Failed_InvoiceDate_Conversion,

    SUM(CASE WHEN
        STR_TO_DATE(Order_Date, '%d-%m-%Y') IS NULL
        THEN 1 ELSE 0 END) AS Failed_Order_Date_Conversion,

    MIN(STR_TO_DATE(InvoiceDate, '%d-%m-%Y %H:%i'))
        AS Earliest_Transaction,

    MAX(STR_TO_DATE(InvoiceDate, '%d-%m-%Y %H:%i'))
        AS Latest_Transaction

FROM ecommerce_staging;

-- Step 6.5.3.1: Validate Maximum Text Lengths

SELECT
    MAX(CHAR_LENGTH(InvoiceNo)) AS Max_InvoiceNo_Length,
    MAX(CHAR_LENGTH(StockCode)) AS Max_StockCode_Length,
    MAX(CHAR_LENGTH(Description)) AS Max_Description_Length,
    MAX(CHAR_LENGTH(CustomerID)) AS Max_CustomerID_Length,
    MAX(CHAR_LENGTH(Country)) AS Max_Country_Length,
    MAX(CHAR_LENGTH(Customer_Status)) AS Max_Customer_Status_Length,
    MAX(CHAR_LENGTH(Transaction_Status)) AS Max_Transaction_Status_Length,
    MAX(CHAR_LENGTH(Quantity_Status)) AS Max_Quantity_Status_Length,
    MAX(CHAR_LENGTH(Price_Status)) AS Max_Price_Status_Length,
    MAX(CHAR_LENGTH(Purchase_Status)) AS Max_Purchase_Status_Length,
    MAX(CHAR_LENGTH(Month_Name)) AS Max_Month_Name_Length,
    MAX(CHAR_LENGTH(Month_Year)) AS Max_Month_Year_Length,
    MAX(CHAR_LENGTH(Day_Name)) AS Max_Day_Name_Length,
    MAX(CHAR_LENGTH(Day_Type)) AS Max_Day_Type_Length
FROM ecommerce_staging;

-- Step 6.5.3.2: Validate Missing Identifiers

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN InvoiceNo IS NULL
        OR TRIM(InvoiceNo) = ''
        THEN 1 ELSE 0 END) AS Missing_InvoiceNo,

    SUM(CASE WHEN StockCode IS NULL
        OR TRIM(StockCode) = ''
        THEN 1 ELSE 0 END) AS Missing_StockCode,

    SUM(CASE WHEN Description IS NULL
        OR TRIM(Description) = ''
        THEN 1 ELSE 0 END) AS Missing_Description,

    SUM(CASE WHEN CustomerID IS NULL
        OR TRIM(CustomerID) = ''
        THEN 1 ELSE 0 END) AS Missing_CustomerID,

    SUM(CASE WHEN Country IS NULL
        OR TRIM(Country) = ''
        THEN 1 ELSE 0 END) AS Missing_Country

FROM ecommerce_staging;

-- Step 6.5.5.1: Create Final Analytical Table

USE ecommerce_customer_retention;

CREATE TABLE ecommerce_transactions (
    Transaction_ID BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    InvoiceNo VARCHAR(15) NOT NULL,
    StockCode VARCHAR(20) NOT NULL,
    Description VARCHAR(100) NOT NULL,
    Quantity INT NOT NULL,
    InvoiceDate DATETIME NOT NULL,
    UnitPrice DECIMAL(18,4) NOT NULL,
    CustomerID VARCHAR(10) NULL,
    Country VARCHAR(50) NOT NULL,
    Customer_Status VARCHAR(15) NOT NULL,
    Transaction_Status VARCHAR(20) NOT NULL,
    Quantity_Status VARCHAR(15) NOT NULL,
    Price_Status VARCHAR(15) NOT NULL,
    Purchase_Status VARCHAR(25) NOT NULL,
    Transaction_Amount DECIMAL(18,4) NOT NULL,
    Order_Date DATE NOT NULL,
    Order_Year SMALLINT NOT NULL,
    Month_Number TINYINT NOT NULL,
    Month_Name VARCHAR(15) NOT NULL,
    Month_Year VARCHAR(15) NOT NULL,
    Year_Month_Number INT NOT NULL,
    Day_Name VARCHAR(15) NOT NULL,
    Day_Number TINYINT NOT NULL,
    Order_Hour TINYINT NOT NULL,
    Day_Type VARCHAR(10) NOT NULL
);

-- Step 6.5.5.2: Verify Final Analytical Table Structure

DESCRIBE ecommerce_transactions;

-- Step 6.5.6.1: Validate Numeric Ranges and Decimal Precision

SELECT
    MIN(CAST(Quantity AS SIGNED)) AS Min_Quantity,
    MAX(CAST(Quantity AS SIGNED)) AS Max_Quantity,

    MIN(CAST(UnitPrice AS DECIMAL(30,10))) AS Min_UnitPrice,
    MAX(CAST(UnitPrice AS DECIMAL(30,10))) AS Max_UnitPrice,

    MIN(CAST(Transaction_Amount AS DECIMAL(30,10)))
        AS Min_Transaction_Amount,

    MAX(CAST(Transaction_Amount AS DECIMAL(30,10)))
        AS Max_Transaction_Amount,

    MAX(CASE
        WHEN UnitPrice LIKE '%.%'
        THEN CHAR_LENGTH(SUBSTRING_INDEX(UnitPrice, '.', -1))
        ELSE 0
    END) AS Max_UnitPrice_Decimal_Places,

    MAX(CASE
        WHEN Transaction_Amount LIKE '%.%'
        THEN CHAR_LENGTH(SUBSTRING_INDEX(Transaction_Amount, '.', -1))
        ELSE 0
    END) AS Max_Amount_Decimal_Places

FROM ecommerce_staging;

-- Step 6.5.6.2: Validate Engineered Numeric Fields

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN Order_Year IS NULL
        OR Order_Year NOT IN ('2010', '2011')
        THEN 1 ELSE 0 END) AS Invalid_Order_Year,

    SUM(CASE WHEN Month_Number IS NULL
        OR Month_Number NOT REGEXP '^([1-9]|1[0-2])$'
        THEN 1 ELSE 0 END) AS Invalid_Month_Number,

    SUM(CASE WHEN Year_Month_Number IS NULL
        OR Year_Month_Number NOT REGEXP
        '^201[01](0[1-9]|1[0-2])$'
        THEN 1 ELSE 0 END) AS Invalid_Year_Month_Number,

    SUM(CASE WHEN Day_Number IS NULL
        OR Day_Number NOT REGEXP '^[1-7]$'
        THEN 1 ELSE 0 END) AS Invalid_Day_Number,

    SUM(CASE WHEN Order_Hour IS NULL
        OR Order_Hour NOT REGEXP '^([0-9]|1[0-9]|2[0-3])$'
        THEN 1 ELSE 0 END) AS Invalid_Order_Hour

FROM ecommerce_staging;

-- Step 6.5.6.3: Validate Engineered Date Field Consistency

SET SESSION lc_time_names = 'en_US';

WITH Date_Validation AS (
    SELECT *,
        STR_TO_DATE(InvoiceDate, '%d-%m-%Y %H:%i')
            AS Converted_InvoiceDate
    FROM ecommerce_staging
)

SELECT
    COUNT(*) AS Total_Records,

    SUM(NOT (STR_TO_DATE(Order_Date, '%d-%m-%Y')
        <=> DATE(Converted_InvoiceDate)))
        AS Incorrect_Order_Date,

    SUM(NOT (Order_Year <=> YEAR(Converted_InvoiceDate)))
        AS Incorrect_Order_Year,

    SUM(NOT (Month_Number <=> MONTH(Converted_InvoiceDate)))
        AS Incorrect_Month_Number,

    SUM(NOT (Month_Name <=> DATE_FORMAT(
        Converted_InvoiceDate, '%M')))
        AS Incorrect_Month_Name,

    SUM(NOT (Month_Year <=> DATE_FORMAT(
        Converted_InvoiceDate, '%b %Y')))
        AS Incorrect_Month_Year,

    SUM(NOT (Year_Month_Number <=>
        EXTRACT(YEAR_MONTH FROM Converted_InvoiceDate)))
        AS Incorrect_Year_Month_Number,

    SUM(NOT (Day_Name <=> DATE_FORMAT(
        Converted_InvoiceDate, '%W')))
        AS Incorrect_Day_Name,

    SUM(NOT (Day_Number <=>
        WEEKDAY(Converted_InvoiceDate) + 1))
        AS Incorrect_Day_Number,

    SUM(NOT (Order_Hour <=> HOUR(Converted_InvoiceDate)))
        AS Incorrect_Order_Hour,

    SUM(NOT (Day_Type <=> CASE
        WHEN WEEKDAY(Converted_InvoiceDate) >= 5
        THEN 'Weekend'
        ELSE 'Weekday'
    END)) AS Incorrect_Day_Type

FROM Date_Validation;

-- Step 6.5.6.4: Convert and Insert Data into Final Analytical Table

INSERT INTO ecommerce_transactions (
    InvoiceNo,
    StockCode,
    Description,
    Quantity,
    InvoiceDate,
    UnitPrice,
    CustomerID,
    Country,
    Customer_Status,
    Transaction_Status,
    Quantity_Status,
    Price_Status,
    Purchase_Status,
    Transaction_Amount,
    Order_Date,
    Order_Year,
    Month_Number,
    Month_Name,
    Month_Year,
    Year_Month_Number,
    Day_Name,
    Day_Number,
    Order_Hour,
    Day_Type
)

SELECT
    InvoiceNo,
    StockCode,
    Description,
    CAST(Quantity AS SIGNED),
    STR_TO_DATE(InvoiceDate, '%d-%m-%Y %H:%i'),
    CAST(UnitPrice AS DECIMAL(18,4)),
    NULLIF(TRIM(CustomerID), ''),
    Country,
    Customer_Status,
    Transaction_Status,
    Quantity_Status,
    Price_Status,
    Purchase_Status,
    CAST(Transaction_Amount AS DECIMAL(18,4)),
    STR_TO_DATE(Order_Date, '%d-%m-%Y'),
    CAST(Order_Year AS SIGNED),
    CAST(Month_Number AS SIGNED),
    Month_Name,
    Month_Year,
    CAST(Year_Month_Number AS SIGNED),
    Day_Name,
    CAST(Day_Number AS SIGNED),
    CAST(Order_Hour AS SIGNED),
    Day_Type

FROM ecommerce_staging;

-- Step 6.5.7.1: Validate Record Count and Primary Key

SELECT
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT Transaction_ID) AS Unique_Transaction_IDs,
    COUNT(*) - COUNT(DISTINCT Transaction_ID) AS Duplicate_IDs,
    MIN(Transaction_ID) AS Minimum_ID,
    MAX(Transaction_ID) AS Maximum_ID,
    SUM(CASE WHEN CustomerID IS NULL
        THEN 1 ELSE 0 END) AS Missing_CustomerID
FROM ecommerce_transactions;

-- Step 6.5.7.2: Validate Monetary Values After Conversion

SELECT
    'Staging Table' AS Dataset,
    COUNT(*) AS Total_Records,
    SUM(CAST(Quantity AS SIGNED)) AS Total_Quantity,
    SUM(CAST(UnitPrice AS DECIMAL(18,4))) AS Total_UnitPrice,
    SUM(CAST(Transaction_Amount AS DECIMAL(18,4)))
        AS Total_Transaction_Amount
FROM ecommerce_staging

UNION ALL

SELECT
    'Analytical Table' AS Dataset,
    COUNT(*) AS Total_Records,
    SUM(Quantity) AS Total_Quantity,
    SUM(UnitPrice) AS Total_UnitPrice,
    SUM(Transaction_Amount) AS Total_Transaction_Amount
FROM ecommerce_transactions;

-- Step 6.5.7.3: Validate Transaction Amount Calculation

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE
        WHEN Transaction_Amount = Quantity * UnitPrice
        THEN 1 ELSE 0
    END) AS Correct_Amount_Records,

    SUM(CASE
        WHEN Transaction_Amount <> Quantity * UnitPrice
        THEN 1 ELSE 0
    END) AS Incorrect_Amount_Records,

    MAX(ABS(Transaction_Amount - (Quantity * UnitPrice)))
        AS Maximum_Amount_Difference,

    SUM(ABS(Transaction_Amount - (Quantity * UnitPrice)))
        AS Total_Absolute_Difference

FROM ecommerce_transactions;

-- Step 6.5.7.4: Validate Converted Date and Time Fields

SELECT
    COUNT(*) AS Total_Records,

    MIN(InvoiceDate) AS Earliest_Transaction,
    MAX(InvoiceDate) AS Latest_Transaction,

    SUM(CASE WHEN Order_Date <> DATE(InvoiceDate)
        THEN 1 ELSE 0 END) AS Incorrect_Order_Date,

    SUM(CASE WHEN Order_Year <> YEAR(InvoiceDate)
        THEN 1 ELSE 0 END) AS Incorrect_Order_Year,

    SUM(CASE WHEN Month_Number <> MONTH(InvoiceDate)
        THEN 1 ELSE 0 END) AS Incorrect_Month_Number,

    SUM(CASE WHEN Year_Month_Number <>
        EXTRACT(YEAR_MONTH FROM InvoiceDate)
        THEN 1 ELSE 0 END) AS Incorrect_Year_Month_Number,

    SUM(CASE WHEN Day_Number <> WEEKDAY(InvoiceDate) + 1
        THEN 1 ELSE 0 END) AS Incorrect_Day_Number,

    SUM(CASE WHEN Order_Hour <> HOUR(InvoiceDate)
        THEN 1 ELSE 0 END) AS Incorrect_Order_Hour,

    SUM(CASE WHEN Day_Type <> CASE
        WHEN WEEKDAY(InvoiceDate) >= 5 THEN 'Weekend'
        ELSE 'Weekday'
        END THEN 1 ELSE 0 END) AS Incorrect_Day_Type

FROM ecommerce_transactions;

-- Step 6.5.7.5: Validate Textual Date Features

SET SESSION lc_time_names = 'en_US';

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN Month_Name <> DATE_FORMAT(InvoiceDate, '%M')
        THEN 1 ELSE 0 END) AS Incorrect_Month_Name,

    SUM(CASE WHEN Month_Year <> DATE_FORMAT(InvoiceDate, '%b %Y')
        THEN 1 ELSE 0 END) AS Incorrect_Month_Year,

    SUM(CASE WHEN Day_Name <> DATE_FORMAT(InvoiceDate, '%W')
        THEN 1 ELSE 0 END) AS Incorrect_Day_Name

FROM ecommerce_transactions;

-- Step 6.5.7.6: Validate Business Classification Consistency

SELECT
    COUNT(*) AS Total_Records,

    SUM(CASE WHEN Customer_Status <> CASE
        WHEN CustomerID IS NULL THEN 'Anonymous'
        ELSE 'Identified'
        END THEN 1 ELSE 0
    END) AS Incorrect_Customer_Status,

    SUM(CASE WHEN Transaction_Status <> CASE
        WHEN InvoiceNo LIKE 'C%' THEN 'Cancelled'
        ELSE 'Non-Cancelled'
        END THEN 1 ELSE 0
    END) AS Incorrect_Transaction_Status,

    SUM(CASE WHEN Quantity_Status <> CASE
        WHEN Quantity > 0 THEN 'Positive'
        WHEN Quantity < 0 THEN 'Negative'
        ELSE 'Zero'
        END THEN 1 ELSE 0
    END) AS Incorrect_Quantity_Status,

    SUM(CASE WHEN Price_Status <> CASE
        WHEN UnitPrice > 0 THEN 'Positive'
        WHEN UnitPrice < 0 THEN 'Negative'
        ELSE 'Zero'
        END THEN 1 ELSE 0
    END) AS Incorrect_Price_Status,

    SUM(CASE WHEN
        (Purchase_Status = 'Valid Purchase')
        <> 
        (Transaction_Status = 'Non-Cancelled'
         AND Quantity > 0
         AND UnitPrice > 0)
        THEN 1 ELSE 0
    END) AS Incorrect_Purchase_Status

FROM ecommerce_transactions;

-- Step 6.6.1: Reconcile Analytical Dataset Record Counts

SELECT
    COUNT(*) AS Total_Master_Records,

    SUM(CASE WHEN Purchase_Status = 'Valid Purchase'
        THEN 1 ELSE 0 END) AS Valid_Purchase_Records,

    SUM(CASE WHEN Purchase_Status = 'Valid Purchase'
        AND CustomerID IS NOT NULL
        THEN 1 ELSE 0 END) AS Identified_Purchase_Records,

    SUM(CASE WHEN Purchase_Status = 'Valid Purchase'
        AND CustomerID IS NULL
        THEN 1 ELSE 0 END) AS Anonymous_Purchase_Records,

    SUM(CASE WHEN Purchase_Status <> 'Valid Purchase'
        THEN 1 ELSE 0 END) AS Excluded_Purchase_Records,

    SUM(CASE WHEN Transaction_Status = 'Cancelled'
        THEN 1 ELSE 0 END) AS Cancellation_Records,

    SUM(CASE WHEN Purchase_Status <> 'Valid Purchase'
        AND Transaction_Status <> 'Cancelled'
        THEN 1 ELSE 0 END) AS Other_Excluded_Records

FROM ecommerce_transactions;

-- Step 6.6.2.1: Create Sales Transactions View

CREATE OR REPLACE VIEW vw_sales_transactions AS

SELECT *
FROM ecommerce_transactions
WHERE Purchase_Status = 'Valid Purchase';

-- Step 6.6.2.2: Verify Sales Transactions View

SELECT COUNT(*) AS Total_Sales_Records
FROM vw_sales_transactions;

-- Step 6.6.2.3: Create Customer Transactions View

CREATE OR REPLACE VIEW vw_customer_transactions AS

SELECT *
FROM vw_sales_transactions
WHERE CustomerID IS NOT NULL;

-- Step 6.6.2.4: Verify Customer Transactions View

SELECT
    COUNT(*) AS Total_Customer_Records,
    COUNT(DISTINCT CustomerID) AS Unique_Customers,
    SUM(CASE WHEN CustomerID IS NULL
        THEN 1 ELSE 0 END) AS Missing_CustomerID
FROM vw_customer_transactions;

-- Step 6.6.2.5: Create Cancellation Transactions View

CREATE OR REPLACE VIEW vw_cancellation_transactions AS

SELECT *
FROM ecommerce_transactions
WHERE Transaction_Status = 'Cancelled';

-- Step 6.6.2.6: Verify Cancellation Transactions View

SELECT
    COUNT(*) AS Total_Cancellation_Records,

    COUNT(DISTINCT InvoiceNo) AS Unique_Cancellation_Invoices,

    SUM(CASE WHEN Quantity < 0
        THEN 1 ELSE 0 END) AS Negative_Quantity_Records,

    SUM(CASE WHEN CustomerID IS NULL
        THEN 1 ELSE 0 END) AS Anonymous_Cancellation_Records,

    ROUND(ABS(SUM(Transaction_Amount)), 2)
        AS Total_Cancellation_Value

FROM vw_cancellation_transactions;

-- Step 6.6.3: Verify All Analytical Views

SELECT
    'Sales Transactions' AS Dataset,
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT InvoiceNo) AS Unique_Invoices,
    COUNT(DISTINCT CustomerID) AS Unique_Customers,
    ROUND(SUM(Transaction_Amount), 2) AS Transaction_Value
FROM vw_sales_transactions

UNION ALL

SELECT
    'Customer Transactions',
    COUNT(*),
    COUNT(DISTINCT InvoiceNo),
    COUNT(DISTINCT CustomerID),
    ROUND(SUM(Transaction_Amount), 2)
FROM vw_customer_transactions

UNION ALL

SELECT
    'Cancellation Transactions',
    COUNT(*),
    COUNT(DISTINCT InvoiceNo),
    COUNT(DISTINCT CustomerID),
    ROUND(SUM(Transaction_Amount), 2)
FROM vw_cancellation_transactions;

-- Step 6.7.1: Reconcile Sales Performance KPIs with Excel

SELECT
    ROUND(SUM(Transaction_Amount), 2)
        AS Gross_Revenue,

    COUNT(DISTINCT InvoiceNo)
        AS Total_Orders,

    SUM(Quantity)
        AS Total_Units_Sold,

    ROUND(
        SUM(Transaction_Amount) /
        NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2
    ) AS Average_Order_Value

FROM vw_sales_transactions;

-- Step 6.7.2: Reconcile Customer Behaviour KPIs with Excel

WITH Customer_Frequency AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders
    FROM vw_customer_transactions
    GROUP BY CustomerID
)

SELECT
    COUNT(*) AS Total_Customers,

    SUM(CASE WHEN Total_Orders >= 2
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN Total_Orders = 1
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    ROUND(
        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS Repeat_Purchase_Rate,

    ROUND(AVG(Total_Orders), 2)
        AS Avg_Purchase_Frequency

FROM Customer_Frequency;

-- Step 6.7.3: Reconcile Cancellation KPIs with Excel

SELECT
    COUNT(DISTINCT InvoiceNo)
        AS Total_Cancellation_Invoices,

    ROUND(ABS(SUM(Transaction_Amount)), 2)
        AS Total_Cancellation_Value

FROM vw_cancellation_transactions;

-- Step 6.7.4.1: Generate Final Excel-MySQL KPI Reconciliation Report

WITH Sales_KPIs AS
(
    SELECT
        ROUND(SUM(Transaction_Amount), 2) AS Gross_Revenue,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders,
        SUM(Quantity) AS Total_Units_Sold,
        ROUND(
            SUM(Transaction_Amount) /
            NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2
        ) AS Average_Order_Value
    FROM vw_sales_transactions
),

Customer_Frequency AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders
    FROM vw_customer_transactions
    GROUP BY CustomerID
),

Customer_KPIs AS
(
    SELECT
        COUNT(*) AS Total_Customers,
        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END) AS Repeat_Customers,
        SUM(CASE WHEN Total_Orders = 1
            THEN 1 ELSE 0 END) AS One_Time_Customers,
        ROUND(
            SUM(CASE WHEN Total_Orders >= 2
                THEN 1 ELSE 0 END) * 100.0 /
            NULLIF(COUNT(*), 0), 2
        ) AS Repeat_Purchase_Rate,
        ROUND(AVG(Total_Orders), 2)
            AS Avg_Purchase_Frequency
    FROM Customer_Frequency
),

Cancellation_KPIs AS
(
    SELECT
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ROUND(ABS(SUM(Transaction_Amount)), 2)
            AS Cancellation_Value
    FROM vw_cancellation_transactions
),

KPI_Reconciliation AS
(
    SELECT 1 AS KPI_ID, 'Gross Revenue' AS KPI_Name,
        10642110.80 AS Excel_Value,
        Gross_Revenue AS MySQL_Value
    FROM Sales_KPIs

    UNION ALL

    SELECT 2, 'Total Orders', 19960, Total_Orders
    FROM Sales_KPIs

    UNION ALL

    SELECT 3, 'Total Units Sold', 5572420, Total_Units_Sold
    FROM Sales_KPIs

    UNION ALL

    SELECT 4, 'Average Order Value', 533.17, Average_Order_Value
    FROM Sales_KPIs

    UNION ALL

    SELECT 5, 'Total Customers', 4338, Total_Customers
    FROM Customer_KPIs

    UNION ALL

    SELECT 6, 'Repeat Customers', 2845, Repeat_Customers
    FROM Customer_KPIs

    UNION ALL

    SELECT 7, 'One-Time Customers', 1493, One_Time_Customers
    FROM Customer_KPIs

    UNION ALL

    SELECT 8, 'Repeat Purchase Rate (%)', 65.58, Repeat_Purchase_Rate
    FROM Customer_KPIs

    UNION ALL

    SELECT 9, 'Average Purchase Frequency', 4.27, Avg_Purchase_Frequency
    FROM Customer_KPIs

    UNION ALL

    SELECT 10, 'Cancellation Invoices', 3836, Cancellation_Invoices
    FROM Cancellation_KPIs

    UNION ALL

    SELECT 11, 'Cancellation Value', 893979.73, Cancellation_Value
    FROM Cancellation_KPIs
)

SELECT
    KPI_Name,
    Excel_Value,
    MySQL_Value,
    ROUND(MySQL_Value - Excel_Value, 2) AS Difference,

    CASE
        WHEN ROUND(MySQL_Value - Excel_Value, 2) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM KPI_Reconciliation
ORDER BY KPI_ID;

-- Step 6.8.1: Inspect Existing Indexes

SHOW INDEX FROM ecommerce_transactions;

-- Step 6.8.2: Example Customer Purchase History Query

SELECT
    InvoiceNo,
    InvoiceDate,
    Transaction_Amount
FROM vw_customer_transactions
WHERE CustomerID = '17850'
ORDER BY InvoiceDate;

-- Step 6.8.3.1: Analyse Customer Query Execution Before Indexing

EXPLAIN
SELECT
    InvoiceNo,
    InvoiceDate,
    Transaction_Amount
FROM vw_customer_transactions
WHERE CustomerID = '17850'
ORDER BY InvoiceDate;

-- Step 6.8.3.2: Measure Actual Query Performance Before Indexing

EXPLAIN ANALYZE
SELECT
    InvoiceNo,
    InvoiceDate,
    Transaction_Amount
FROM vw_customer_transactions
WHERE CustomerID = '17850'
ORDER BY InvoiceDate;

-- Step 6.8.4.1: Create Customer-Date Composite Index

CREATE INDEX idx_customer_date
ON ecommerce_transactions (CustomerID, InvoiceDate);

-- Step 6.8.4.2: Verify Customer-Date Composite Index

SHOW INDEX FROM ecommerce_transactions
WHERE Key_name = 'idx_customer_date';

-- Step 6.8.5.1: Analyse Customer Query Execution After Indexing

EXPLAIN
SELECT
    InvoiceNo,
    InvoiceDate,
    Transaction_Amount
FROM vw_customer_transactions
WHERE CustomerID = '17850'
ORDER BY InvoiceDate;

-- Step 6.8.5.2: Measure Actual Query Performance After Indexing

EXPLAIN ANALYZE
SELECT
    InvoiceNo,
    InvoiceDate,
    Transaction_Amount
FROM vw_customer_transactions
WHERE CustomerID = '17850'
ORDER BY InvoiceDate;

-- Step 6.8.6.1: Verify Database Tables and Analytical Views

SELECT
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_customer_retention'
ORDER BY TABLE_TYPE, TABLE_NAME;

-- Step 6.8.6.2: Verify Final Database Record Counts

SELECT
    'Staging Table' AS Dataset,
    COUNT(*) AS Total_Records
FROM ecommerce_staging

UNION ALL

SELECT
    'Master Analytical Table',
    COUNT(*)
FROM ecommerce_transactions

UNION ALL

SELECT
    'Sales Transactions View',
    COUNT(*)
FROM vw_sales_transactions

UNION ALL

SELECT
    'Customer Transactions View',
    COUNT(*)
FROM vw_customer_transactions

UNION ALL

SELECT
    'Cancellation Transactions View',
    COUNT(*)
FROM vw_cancellation_transactions;

-- Step 6.8.6.3: Verify Final Database Indexes

SELECT
    INDEX_NAME,
    NON_UNIQUE,
    SEQ_IN_INDEX,
    COLUMN_NAME,
    INDEX_TYPE,
    IS_VISIBLE
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_customer_retention'
    AND TABLE_NAME = 'ecommerce_transactions'
ORDER BY INDEX_NAME, SEQ_IN_INDEX;