-- =====================================================
-- PROJECT: E-Commerce Customer Retention Analysis
-- FILE: 04_Tableau_Dashboard_Validation.sql
-- OBJECTIVE: Validate Tableau Dashboard Metrics
-- =====================================================

USE ecommerce_customer_retention;

-- Inspect available tables and views

SHOW FULL TABLES;

-- =====================================================
-- STEP 10.2: Verify Tableau Source View Structures
-- =====================================================

-- 10.2.1 Customer Data Structure

DESCRIBE vw_tableau_customers;

-- 10.2.2 Sales Data Structure

DESCRIBE vw_tableau_sales;

DESCRIBE vw_tableau_customers;

-- =====================================================
-- STEP 10.3: Executive Overview Dashboard Validation
-- =====================================================

-- 10.3.1 Combined KPI Validation

SELECT
    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    SUM(Repeat_Customer_Flag)
        AS Repeat_Customers,

    ROUND(
        SUM(Repeat_Customer_Flag) * 100.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Repeat_Customer_Rate,

    SUM(Active_Customer_Flag)
        AS Active_Customers,

    ROUND(
        SUM(Active_Customer_Flag) * 100.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Active_Customer_Rate,

    ROUND(SUM(Total_Revenue), 2)
        AS Customer_Revenue,

    SUM(Total_Orders)
        AS Total_Orders,

    ROUND(
        SUM(Total_Revenue)
        / NULLIF(SUM(Total_Orders), 0),
        2
    ) AS Average_Order_Value

FROM vw_tableau_customers;

-- 10.3.2 Customer-Level Data Integrity Validation

SELECT
    COUNT(*) AS Total_Records,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(CustomerID) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customer_Records,

    SUM(
        CASE
            WHEN CustomerID IS NULL THEN 1
            ELSE 0
        END
    ) AS Null_Customer_IDs,

    SUM(
        CASE
            WHEN Total_Revenue IS NULL THEN 1
            ELSE 0
        END
    ) AS Null_Revenue_Records,

    SUM(
        CASE
            WHEN Total_Orders <= 0 THEN 1
            ELSE 0
        END
    ) AS Invalid_Order_Records

FROM vw_tableau_customers;

-- 10.3.3 Transaction-Level Revenue and Order Reconciliation

SELECT
    COUNT(*) AS Identified_Sales_Records,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    COUNT(DISTINCT InvoiceNo)
        AS Total_Orders,

    ROUND(SUM(Transaction_Amount), 2)
        AS Customer_Revenue,

    ROUND(
        SUM(Transaction_Amount)
        / NULLIF(COUNT(DISTINCT InvoiceNo), 0),
        2
    ) AS Average_Order_Value,

    ROUND(
        SUM(Transaction_Amount)
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Revenue_Per_Customer,

    ROUND(
        COUNT(DISTINCT InvoiceNo) * 1.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Purchase_Frequency

FROM vw_tableau_sales

WHERE Identified_Customer_Flag = 1;

-- =====================================================
-- STEP 10.4: Executive Overview Chart Validation
-- =====================================================

-- 10.4.1 Monthly Customer Revenue Trend

SELECT
    Year_Month_Number,
    Month_Year,

    COUNT(DISTINCT CustomerID)
        AS Monthly_Customers,

    COUNT(DISTINCT InvoiceNo)
        AS Monthly_Orders,

    ROUND(SUM(Transaction_Amount), 2)
        AS Monthly_Customer_Revenue

FROM vw_tableau_sales

WHERE Identified_Customer_Flag = 1
    AND Partial_Month_Flag = 0

GROUP BY
    Year_Month_Number,
    Month_Year

ORDER BY Year_Month_Number;

-- 10.4.2 Customer Purchase Behaviour Validation

SELECT
    Customer_Type,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0
        / SUM(COUNT(DISTINCT CustomerID)) OVER (),
        2
    ) AS Customer_Percentage

FROM vw_tableau_customers

GROUP BY Customer_Type

ORDER BY Total_Customers DESC;

-- 10.4.3 Revenue by Customer Value Segment Validation

SELECT
    Customer_Value_Segment,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(SUM(Total_Revenue), 2)
        AS Segment_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0
        / SUM(SUM(Total_Revenue)) OVER (),
        2
    ) AS Revenue_Contribution_Percentage

FROM vw_tableau_customers

GROUP BY Customer_Value_Segment

ORDER BY Segment_Revenue DESC;

-- 10.4.4 Customer Activity Status Validation

SELECT
    Recency_Segment,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0
        / SUM(COUNT(DISTINCT CustomerID)) OVER (),
        2
    ) AS Customer_Percentage,

    MIN(Recency_Days)
        AS Minimum_Recency_Days,

    MAX(Recency_Days)
        AS Maximum_Recency_Days

FROM vw_tableau_customers

GROUP BY
    Recency_Segment,
    Recency_Sort_Order

ORDER BY Recency_Sort_Order;

-- 10.4.5 Recency Sort Order Validation

SELECT DISTINCT
    Recency_Segment,
    Recency_Sort_Order

FROM vw_tableau_customers

ORDER BY Recency_Sort_Order ASC;

-- =====================================================
-- STEP 10.5: Customer Segmentation KPI Validation
-- =====================================================

-- 10.5.1 Combined KPI Validation

SELECT
    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    SUM(High_Value_Flag)
        AS High_Value_Customers,

    ROUND(
        SUM(High_Value_Flag) * 100.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS High_Value_Customer_Rate,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    ROUND(
        SUM(Total_Orders) * 1.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Purchase_Frequency,

    ROUND(
        SUM(Total_Revenue)
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Revenue_Per_Customer

FROM vw_tableau_customers;

-- 10.5.2 High-Value Customer Classification Validation

SELECT
    Customer_Value_Segment,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    SUM(High_Value_Flag)
        AS High_Value_Customers,

    SUM(
        CASE
            WHEN High_Value_Flag = 0 THEN 1
            ELSE 0
        END
    ) AS Non_High_Value_Customers,

    SUM(
        CASE
            WHEN Customer_Value_Segment IN
                 ('Platinum', 'Gold')
                 AND High_Value_Flag = 1 THEN 0

            WHEN Customer_Value_Segment IN
                 ('Silver', 'Bronze')
                 AND High_Value_Flag = 0 THEN 0

            ELSE 1
        END
    ) AS Classification_Errors

FROM vw_tableau_customers

GROUP BY
    Customer_Value_Segment,
    Value_Sort_Order

ORDER BY Value_Sort_Order;

-- =====================================================
-- STEP 10.6: Customer Segmentation Chart Validation
-- =====================================================

-- 10.6.1 RFM Customer Distribution Validation

SELECT
    RFM_Segment,

    RFM_Sort_Order,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0
        / NULLIF(
            SUM(COUNT(DISTINCT CustomerID)) OVER (),
            0
        ),
        2
    ) AS Customer_Share_Percentage

FROM vw_tableau_customers

GROUP BY
    RFM_Segment,
    RFM_Sort_Order

ORDER BY RFM_Sort_Order ASC;

-- 10.6.2 RFM Revenue Contribution Validation

SELECT
    RFM_Segment,

    RFM_Sort_Order,

    ROUND(SUM(Total_Revenue), 2)
        AS Segment_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0
        / NULLIF(
            SUM(SUM(Total_Revenue)) OVER (),
            0
        ),
        2
    ) AS Revenue_Contribution_Percentage

FROM vw_tableau_customers

GROUP BY
    RFM_Segment,
    RFM_Sort_Order

ORDER BY RFM_Sort_Order ASC;

-- 10.6.3 Recency-Frequency Heatmap Validation

SELECT
    F_Score AS Frequency_Score,

    R_Score AS Recency_Score,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0
        / NULLIF(
            SUM(COUNT(DISTINCT CustomerID)) OVER (),
            0
        ),
        2
    ) AS Customer_Share_Percentage

FROM vw_tableau_customers

GROUP BY
    F_Score,
    R_Score

ORDER BY
    F_Score DESC,
    R_Score ASC;
    
-- 10.6.4 Customer Segment Performance Validation

SELECT
    RFM_Segment,

    COUNT(DISTINCT CustomerID)
        AS Total_Customers,

    ROUND(
        SUM(Total_Revenue)
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Revenue_Per_Customer,

    ROUND(
        SUM(Total_Orders) * 1.0
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        2
    ) AS Average_Purchase_Frequency,

    ROUND(
        AVG(Recency_Days),
        2
    ) AS Average_Recency_Days

FROM vw_tableau_customers

GROUP BY
    RFM_Segment,
    RFM_Sort_Order

ORDER BY RFM_Sort_Order ASC;

-- Dashboard 3: Australia Monthly Cancellation Validation

USE ecommerce_customer_retention;

SELECT
    DATE_FORMAT(Order_Date, '%Y-%m') AS Order_Month,
    COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
    COUNT(DISTINCT CustomerID) AS Customers,
    ROUND(SUM(Cancellation_Value), 2) AS Cancellation_Value,
    ROUND(
        SUM(SUM(Cancellation_Value)) OVER (),
        2
    ) AS Total_Cancellation_Value

FROM vw_tableau_cancellations

WHERE Country = 'Australia'
    AND Identified_Customer_Flag = 1
    AND Partial_Month_Flag = 0

GROUP BY DATE_FORMAT(Order_Date, '%Y-%m')

ORDER BY Order_Month;

-- =====================================================
-- Dashboard 3: Customer Retention & Risk Analysis
-- Validation: Platinum Customer Value Segment
-- =====================================================

USE ecommerce_customer_retention;

SELECT
    COUNT(DISTINCT CustomerID) AS Total_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    ROUND(
        SUM(Inactive_Flag) * 100.0 /
        COUNT(DISTINCT CustomerID), 2
    ) AS Inactive_Customer_Rate,

    ROUND(
        SUM(Inactive_Historical_Revenue), 2
    ) AS Inactive_Historical_Revenue,

    ROUND(
        AVG(Days_To_Second_Purchase), 2
    ) AS Avg_Days_To_Second_Purchase,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    SUM(Repeat_Customer_Flag) AS Repeat_Customers

FROM vw_tableau_customers

WHERE Customer_Value_Segment = 'Platinum';

-- Dashboard 3: RFM Segment Validation - Champions

SELECT
    COUNT(DISTINCT CustomerID) AS Total_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    ROUND(
        SUM(Inactive_Flag) * 100.0 /
        COUNT(DISTINCT CustomerID), 2
    ) AS Inactive_Customer_Rate,

    ROUND(
        COALESCE(SUM(Inactive_Historical_Revenue), 0), 2
    ) AS Inactive_Historical_Revenue,

    ROUND(
        AVG(Days_To_Second_Purchase), 2
    ) AS Avg_Days_To_Second_Purchase,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    SUM(Repeat_Customer_Flag) AS Repeat_Customers

FROM vw_tableau_customers

WHERE RFM_Segment = 'Champions';

-- Dashboard 3: Australia Country Filter Validation

USE ecommerce_customer_retention;

SELECT
    COUNT(DISTINCT c.CustomerID) AS Total_Customers,

    SUM(c.Inactive_Flag) AS Inactive_Customers,

    ROUND(
        SUM(c.Inactive_Flag) * 100.0 /
        COUNT(DISTINCT c.CustomerID), 2
    ) AS Inactive_Customer_Rate,

    ROUND(
        SUM(c.Inactive_Historical_Revenue), 2
    ) AS Inactive_Historical_Revenue,

    ROUND(
        AVG(c.Days_To_Second_Purchase), 2
    ) AS Avg_Days_To_Second_Purchase,

    SUM(c.Cancellation_Flag) AS Customers_With_Cancels,

    SUM(c.Repeat_Customer_Flag) AS Repeat_Customers

FROM vw_tableau_customers c

WHERE c.CustomerID IN (
    SELECT DISTINCT CustomerID
    FROM vw_tableau_sales
    WHERE Country = 'Australia'
      AND Identified_Customer_Flag = 1
);