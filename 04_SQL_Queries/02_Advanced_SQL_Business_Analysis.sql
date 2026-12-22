-- =====================================================
-- Project: E-commerce Customer Behaviour &
--          Retention Intelligence
-- Author: Pratik Khande
-- Phase: Step 7 - Advanced SQL Business Analysis
-- Tools: MySQL
-- =====================================================

-- Step 7.1.1: Select the Project Database

USE ecommerce_customer_retention;

-- Step 7.1.2: Verify Analytical Environment

SELECT
    DATABASE() AS Active_Database,

    (SELECT COUNT(*)
     FROM vw_sales_transactions)
        AS Sales_Records,

    (SELECT COUNT(*)
     FROM vw_customer_transactions)
        AS Customer_Records,

    (SELECT COUNT(*)
     FROM vw_cancellation_transactions)
        AS Cancellation_Records,

    (SELECT COUNT(DISTINCT CustomerID)
     FROM vw_customer_transactions)
        AS Unique_Customers;
        
-- Step 7.2.1: Calculate Customer-Level Purchase Metrics

SELECT
    CustomerID,

    MIN(Order_Date) AS First_Purchase_Date,

    MAX(Order_Date) AS Last_Purchase_Date,

    COUNT(DISTINCT InvoiceNo) AS Total_Orders,

    SUM(Quantity) AS Total_Units_Purchased,

    ROUND(SUM(Transaction_Amount), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Transaction_Amount) /
        NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2
    ) AS Average_Order_Value,

    DATEDIFF(
        MAX(Order_Date),
        MIN(Order_Date)
    ) AS Customer_Active_Days

FROM vw_customer_transactions

GROUP BY CustomerID

ORDER BY CustomerID;

-- Step 7.2.2: Create Customer Purchase Summary View

CREATE OR REPLACE VIEW vw_customer_purchase_summary AS

SELECT
    CustomerID,

    MIN(Order_Date) AS First_Purchase_Date,

    MAX(Order_Date) AS Last_Purchase_Date,

    COUNT(DISTINCT InvoiceNo) AS Total_Orders,

    SUM(Quantity) AS Total_Units_Purchased,

    ROUND(SUM(Transaction_Amount), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Transaction_Amount) /
        NULLIF(COUNT(DISTINCT InvoiceNo), 0), 2
    ) AS Average_Order_Value,

    DATEDIFF(
        MAX(Order_Date),
        MIN(Order_Date)
    ) AS Customer_Active_Days

FROM vw_customer_transactions

GROUP BY CustomerID;

-- Step 7.2.3: Validate Customer Purchase Summary View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers,

    SUM(Total_Orders) AS Total_Customer_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Customer_Revenue,

    SUM(CASE WHEN Total_Orders <= 0
        THEN 1 ELSE 0 END)
        AS Invalid_Order_Count,

    SUM(CASE WHEN Total_Revenue <= 0
        THEN 1 ELSE 0 END)
        AS Invalid_Revenue_Count,

    SUM(CASE WHEN Customer_Active_Days < 0
        THEN 1 ELSE 0 END)
        AS Invalid_Active_Days,

    SUM(CASE WHEN First_Purchase_Date > Last_Purchase_Date
        THEN 1 ELSE 0 END)
        AS Invalid_Purchase_Dates

FROM vw_customer_purchase_summary;

-- Step 7.3.1: Analyse Repeat and One-Time Customer Behaviour

WITH Customer_Classification AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Total_Orders >= 2 THEN 'Repeat'
            ELSE 'One-Time'
        END AS Customer_Type

    FROM vw_customer_purchase_summary
)

SELECT
    Customer_Type,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Contribution_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Avg_Revenue_Per_Customer,

    ROUND(AVG(Total_Orders), 2)
        AS Avg_Orders_Per_Customer,

    ROUND(
        SUM(Total_Revenue) /
        NULLIF(SUM(Total_Orders), 0), 2
    ) AS Average_Order_Value

FROM Customer_Classification

GROUP BY Customer_Type

ORDER BY Total_Customers DESC;

-- Step 7.3.2: Create Customer Behaviour Classification View

CREATE OR REPLACE VIEW vw_customer_behaviour AS

SELECT
    CustomerID,
    First_Purchase_Date,
    Last_Purchase_Date,
    Total_Orders,
    Total_Units_Purchased,
    Total_Revenue,
    Average_Order_Value,
    Customer_Active_Days,

    CASE
        WHEN Total_Orders >= 2 THEN 'Repeat'
        WHEN Total_Orders = 1 THEN 'One-Time'
        ELSE 'Unknown'
    END AS Customer_Type

FROM vw_customer_purchase_summary;

-- Step 7.3.3: Validate Customer Behaviour View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN Customer_Type = 'One-Time'
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    SUM(CASE WHEN Customer_Type = 'Unknown'
        THEN 1 ELSE 0 END) AS Unknown_Customers,

    ROUND(
        SUM(CASE WHEN Customer_Type = 'Repeat'
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS Repeat_Purchase_Rate,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    SUM(CASE
        WHEN Customer_Type = 'Repeat' AND Total_Orders >= 2
            THEN 0
        WHEN Customer_Type = 'One-Time' AND Total_Orders = 1
            THEN 0
        ELSE 1
    END) AS Incorrect_Classifications

FROM vw_customer_behaviour;

-- Step 7.4.2: Analyse Purchase Frequency Distribution

WITH Frequency_Segmentation AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Total_Orders = 1 THEN 'One-Time'
            WHEN Total_Orders BETWEEN 2 AND 3
                THEN 'Occasional'
            WHEN Total_Orders BETWEEN 4 AND 5
                THEN 'Regular'
            WHEN Total_Orders BETWEEN 6 AND 10
                THEN 'Frequent'
            WHEN Total_Orders >= 11
                THEN 'Highly Frequent'
            ELSE 'Unknown'
        END AS Frequency_Segment

    FROM vw_customer_behaviour
)

SELECT
    Frequency_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Contribution_Percentage,

    ROUND(AVG(Total_Orders), 2)
        AS Avg_Orders_Per_Customer,

    ROUND(AVG(Total_Revenue), 2)
        AS Avg_Revenue_Per_Customer,

    ROUND(
        SUM(Total_Revenue) /
        NULLIF(SUM(Total_Orders), 0), 2
    ) AS Average_Order_Value

FROM Frequency_Segmentation

GROUP BY Frequency_Segment

ORDER BY MIN(Total_Orders);

-- Step 7.4.4: Create Customer Frequency Segmentation View

CREATE OR REPLACE VIEW vw_customer_frequency_segments AS

SELECT
    *,

    CASE
        WHEN Total_Orders = 1 THEN 'One-Time'
        WHEN Total_Orders BETWEEN 2 AND 3
            THEN 'Occasional'
        WHEN Total_Orders BETWEEN 4 AND 5
            THEN 'Regular'
        WHEN Total_Orders BETWEEN 6 AND 10
            THEN 'Frequent'
        WHEN Total_Orders >= 11
            THEN 'Highly Frequent'
        ELSE 'Unknown'
    END AS Frequency_Segment,

    CASE
        WHEN Total_Orders = 1 THEN 1
        WHEN Total_Orders BETWEEN 2 AND 3 THEN 2
        WHEN Total_Orders BETWEEN 4 AND 5 THEN 3
        WHEN Total_Orders BETWEEN 6 AND 10 THEN 4
        WHEN Total_Orders >= 11 THEN 5
        ELSE 6
    END AS Frequency_Sort_Order

FROM vw_customer_behaviour;

-- Step 7.4.5: Validate Customer Frequency Segmentation View

SELECT
    Frequency_Segment,
    Frequency_Sort_Order,

    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    MIN(Total_Orders) AS Minimum_Orders,

    MAX(Total_Orders) AS Maximum_Orders,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    SUM(
        CASE
            WHEN Frequency_Segment = 'One-Time'
                AND Total_Orders = 1
                AND Frequency_Sort_Order = 1 THEN 0

            WHEN Frequency_Segment = 'Occasional'
                AND Total_Orders BETWEEN 2 AND 3
                AND Frequency_Sort_Order = 2 THEN 0

            WHEN Frequency_Segment = 'Regular'
                AND Total_Orders BETWEEN 4 AND 5
                AND Frequency_Sort_Order = 3 THEN 0

            WHEN Frequency_Segment = 'Frequent'
                AND Total_Orders BETWEEN 6 AND 10
                AND Frequency_Sort_Order = 4 THEN 0

            WHEN Frequency_Segment = 'Highly Frequent'
                AND Total_Orders >= 11
                AND Frequency_Sort_Order = 5 THEN 0

            ELSE 1
        END
    ) AS Incorrect_Classifications

FROM vw_customer_frequency_segments

GROUP BY
    Frequency_Segment,
    Frequency_Sort_Order

ORDER BY Frequency_Sort_Order;

-- Step 7.5.1: Validate Order-Level Granularity

WITH Invoice_Validation AS
(
    SELECT
        InvoiceNo,

        COUNT(*) AS Transaction_Lines,

        COUNT(DISTINCT CustomerID)
            AS Customers_Per_Invoice,

        COUNT(DISTINCT InvoiceDate)
            AS Timestamps_Per_Invoice,

        COUNT(DISTINCT Order_Date)
            AS Dates_Per_Invoice

    FROM vw_customer_transactions

    GROUP BY InvoiceNo
)

SELECT
    COUNT(*) AS Total_Unique_Invoices,

    SUM(Transaction_Lines)
        AS Total_Transaction_Lines,

    SUM(CASE WHEN Customers_Per_Invoice <> 1
        THEN 1 ELSE 0 END)
        AS Invoices_With_Invalid_Customers,

    SUM(CASE WHEN Timestamps_Per_Invoice <> 1
        THEN 1 ELSE 0 END)
        AS Invoices_With_Invalid_Timestamps,

    SUM(CASE WHEN Dates_Per_Invoice <> 1
        THEN 1 ELSE 0 END)
        AS Invoices_With_Invalid_Dates,

    MAX(Transaction_Lines)
        AS Maximum_Lines_Per_Invoice,

    ROUND(AVG(Transaction_Lines), 2)
        AS Average_Lines_Per_Invoice

FROM Invoice_Validation;

-- Step 7.5.1A: Investigate Inconsistent Invoice Timestamps

SELECT
    InvoiceNo,

    CustomerID,

    COUNT(*) AS Transaction_Lines,

    COUNT(DISTINCT InvoiceDate)
        AS Unique_Timestamps,

    MIN(InvoiceDate)
        AS Earliest_Timestamp,

    MAX(InvoiceDate)
        AS Latest_Timestamp,

    TIMESTAMPDIFF(
        MINUTE,
        MIN(InvoiceDate),
        MAX(InvoiceDate)
    ) AS Timestamp_Difference_Minutes,

    COUNT(DISTINCT Order_Date)
        AS Unique_Order_Dates

FROM vw_customer_transactions

GROUP BY
    InvoiceNo,
    CustomerID

HAVING COUNT(DISTINCT InvoiceDate) > 1

ORDER BY
    Timestamp_Difference_Minutes DESC,
    InvoiceNo;
    
-- Step 7.5.2: Create Customer Order-Level View
-- Use earliest invoice timestamp to standardise
-- minor timestamp inconsistencies within invoices

CREATE OR REPLACE VIEW vw_customer_orders AS

SELECT
    CustomerID,

    InvoiceNo,

    MIN(InvoiceDate) AS Order_Timestamp,

    MIN(Order_Date) AS Order_Date,

    COUNT(*) AS Transaction_Lines,

    COUNT(DISTINCT StockCode) AS Distinct_Stock_Codes,

    SUM(Quantity) AS Total_Units,

    SUM(Transaction_Amount) AS Order_Revenue

FROM vw_customer_transactions

GROUP BY
    CustomerID,
    InvoiceNo;
    
-- Step 7.5.3: Validate Customer Order-Level View

SELECT
    COUNT(*) AS Total_Orders,

    COUNT(DISTINCT InvoiceNo) AS Unique_Invoices,

    COUNT(*) - COUNT(DISTINCT InvoiceNo)
        AS Duplicate_Invoices,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    SUM(Transaction_Lines) AS Total_Transaction_Lines,

    ROUND(SUM(Order_Revenue), 2) AS Total_Revenue,

    SUM(CASE WHEN Order_Revenue <= 0
        THEN 1 ELSE 0 END) AS Invalid_Order_Revenue,

    SUM(CASE WHEN Total_Units <= 0
        THEN 1 ELSE 0 END) AS Invalid_Order_Quantity,

    SUM(CASE WHEN DATE(Order_Timestamp) <> Order_Date
        THEN 1 ELSE 0 END) AS Incorrect_Order_Dates,

    MIN(Order_Timestamp) AS Earliest_Order,

    MAX(Order_Timestamp) AS Latest_Order

FROM vw_customer_orders;

-- Step 7.5.4.2: Rank Customer Purchases Using ROW_NUMBER()

SELECT
    CustomerID,
    InvoiceNo,
    Order_Timestamp,
    Order_Date,
    ROUND(Order_Revenue, 2) AS Order_Revenue,

    ROW_NUMBER() OVER (
        PARTITION BY CustomerID
        ORDER BY Order_Timestamp, InvoiceNo
    ) AS Purchase_Sequence

FROM vw_customer_orders

ORDER BY
    CustomerID,
    Purchase_Sequence

LIMIT 30;

-- Step 7.5.5.1: Calculate Time to Second Purchase for Each Customer

WITH Ranked_Purchases AS
(
    SELECT
        CustomerID,
        InvoiceNo,
        Order_Date,

        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY Order_Timestamp, InvoiceNo
        ) AS Purchase_Sequence

    FROM vw_customer_orders
),

Customer_Purchase_Dates AS
(
    SELECT
        CustomerID,

        MAX(CASE WHEN Purchase_Sequence = 1
            THEN Order_Date END)
            AS First_Purchase_Date,

        MAX(CASE WHEN Purchase_Sequence = 2
            THEN Order_Date END)
            AS Second_Purchase_Date

    FROM Ranked_Purchases

    GROUP BY CustomerID
)

SELECT
    CustomerID,
    First_Purchase_Date,
    Second_Purchase_Date,

    DATEDIFF(
        Second_Purchase_Date,
        First_Purchase_Date
    ) AS Days_To_Second_Purchase,

    CASE
        WHEN Second_Purchase_Date IS NOT NULL
            THEN 'Repeat'
        ELSE 'One-Time'
    END AS Customer_Type

FROM Customer_Purchase_Dates

ORDER BY CustomerID

LIMIT 20;

-- Step 7.5.5.2: Calculate Overall Second-Purchase KPIs

WITH Ranked_Purchases AS
(
    SELECT
        CustomerID,
        Order_Date,

        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY Order_Timestamp, InvoiceNo
        ) AS Purchase_Sequence

    FROM vw_customer_orders
),

Customer_Purchase_Dates AS
(
    SELECT
        CustomerID,

        MAX(CASE WHEN Purchase_Sequence = 1
            THEN Order_Date END)
            AS First_Purchase_Date,

        MAX(CASE WHEN Purchase_Sequence = 2
            THEN Order_Date END)
            AS Second_Purchase_Date

    FROM Ranked_Purchases

    GROUP BY CustomerID
),

Purchase_Intervals AS
(
    SELECT
        CustomerID,
        First_Purchase_Date,
        Second_Purchase_Date,

        DATEDIFF(
            Second_Purchase_Date,
            First_Purchase_Date
        ) AS Days_To_Second_Purchase

    FROM Customer_Purchase_Dates
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(Second_Purchase_Date)
        AS Repeat_Customers,

    SUM(CASE WHEN Second_Purchase_Date IS NULL
        THEN 1 ELSE 0 END)
        AS One_Time_Customers,

    ROUND(AVG(Days_To_Second_Purchase), 2)
        AS Avg_Days_To_Second_Purchase,

    MIN(Days_To_Second_Purchase)
        AS Minimum_Days,

    MAX(Days_To_Second_Purchase)
        AS Maximum_Days,

    SUM(CASE WHEN Days_To_Second_Purchase = 0
        THEN 1 ELSE 0 END)
        AS Same_Day_Repeat_Customers,

    SUM(CASE WHEN Days_To_Second_Purchase < 0
        THEN 1 ELSE 0 END)
        AS Invalid_Purchase_Intervals

FROM Purchase_Intervals;

-- Step 7.5.6.2: Analyse Second-Purchase Time Distribution

WITH Ranked_Purchases AS
(
    SELECT
        CustomerID,
        Order_Date,

        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY Order_Timestamp, InvoiceNo
        ) AS Purchase_Sequence

    FROM vw_customer_orders
),

Customer_Purchase_Dates AS
(
    SELECT
        CustomerID,

        MAX(CASE WHEN Purchase_Sequence = 1
            THEN Order_Date END)
            AS First_Purchase_Date,

        MAX(CASE WHEN Purchase_Sequence = 2
            THEN Order_Date END)
            AS Second_Purchase_Date

    FROM Ranked_Purchases

    GROUP BY CustomerID
),

Purchase_Intervals AS
(
    SELECT
        CustomerID,

        DATEDIFF(
            Second_Purchase_Date,
            First_Purchase_Date
        ) AS Days_To_Second_Purchase

    FROM Customer_Purchase_Dates

    WHERE Second_Purchase_Date IS NOT NULL
),

Interval_Segmentation AS
(
    SELECT
        CustomerID,
        Days_To_Second_Purchase,

        CASE
            WHEN Days_To_Second_Purchase = 0
                THEN 'Same Day'
            WHEN Days_To_Second_Purchase BETWEEN 1 AND 7
                THEN 'Within 1 Week'
            WHEN Days_To_Second_Purchase BETWEEN 8 AND 30
                THEN '8-30 Days'
            WHEN Days_To_Second_Purchase BETWEEN 31 AND 60
                THEN '31-60 Days'
            WHEN Days_To_Second_Purchase BETWEEN 61 AND 90
                THEN '61-90 Days'
            WHEN Days_To_Second_Purchase BETWEEN 91 AND 180
                THEN '91-180 Days'
            WHEN Days_To_Second_Purchase >= 181
                THEN 'Over 180 Days'
            ELSE 'Unknown'
        END AS Purchase_Interval_Segment

    FROM Purchase_Intervals
)

SELECT
    Purchase_Interval_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    ROUND(
        SUM(COUNT(*)) OVER (
            ORDER BY MIN(Days_To_Second_Purchase)
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Cumulative_Percentage,

    ROUND(AVG(Days_To_Second_Purchase), 2)
        AS Average_Days,

    MIN(Days_To_Second_Purchase) AS Minimum_Days,

    MAX(Days_To_Second_Purchase) AS Maximum_Days

FROM Interval_Segmentation

GROUP BY Purchase_Interval_Segment

ORDER BY MIN(Days_To_Second_Purchase);

-- Step 7.5.8.1: Create Customer Second-Purchase Analysis View

CREATE OR REPLACE VIEW vw_customer_second_purchase AS

WITH Ranked_Purchases AS
(
    SELECT
        CustomerID,
        Order_Date,

        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY Order_Timestamp, InvoiceNo
        ) AS Purchase_Sequence

    FROM vw_customer_orders
),

Customer_Purchase_Dates AS
(
    SELECT
        CustomerID,

        MAX(CASE WHEN Purchase_Sequence = 1
            THEN Order_Date END)
            AS First_Purchase_Date,

        MAX(CASE WHEN Purchase_Sequence = 2
            THEN Order_Date END)
            AS Second_Purchase_Date

    FROM Ranked_Purchases

    GROUP BY CustomerID
),

Purchase_Intervals AS
(
    SELECT
        CustomerID,
        First_Purchase_Date,
        Second_Purchase_Date,

        DATEDIFF(
            Second_Purchase_Date,
            First_Purchase_Date
        ) AS Days_To_Second_Purchase

    FROM Customer_Purchase_Dates
)

SELECT
    CustomerID,
    First_Purchase_Date,
    Second_Purchase_Date,
    Days_To_Second_Purchase,

    CASE
        WHEN Second_Purchase_Date IS NOT NULL
            THEN 'Repeat'
        ELSE 'One-Time'
    END AS Customer_Type,

    CASE
        WHEN Days_To_Second_Purchase IS NULL
            THEN 'No Second Purchase'
        WHEN Days_To_Second_Purchase = 0
            THEN 'Same Day'
        WHEN Days_To_Second_Purchase BETWEEN 1 AND 7
            THEN 'Within 1 Week'
        WHEN Days_To_Second_Purchase BETWEEN 8 AND 30
            THEN '8-30 Days'
        WHEN Days_To_Second_Purchase BETWEEN 31 AND 60
            THEN '31-60 Days'
        WHEN Days_To_Second_Purchase BETWEEN 61 AND 90
            THEN '61-90 Days'
        WHEN Days_To_Second_Purchase BETWEEN 91 AND 180
            THEN '91-180 Days'
        WHEN Days_To_Second_Purchase >= 181
            THEN 'Over 180 Days'
        ELSE 'Unknown'
    END AS Purchase_Interval_Segment,

    CASE
        WHEN Days_To_Second_Purchase = 0 THEN 1
        WHEN Days_To_Second_Purchase BETWEEN 1 AND 7 THEN 2
        WHEN Days_To_Second_Purchase BETWEEN 8 AND 30 THEN 3
        WHEN Days_To_Second_Purchase BETWEEN 31 AND 60 THEN 4
        WHEN Days_To_Second_Purchase BETWEEN 61 AND 90 THEN 5
        WHEN Days_To_Second_Purchase BETWEEN 91 AND 180 THEN 6
        WHEN Days_To_Second_Purchase >= 181 THEN 7
        WHEN Days_To_Second_Purchase IS NULL THEN 8
        ELSE 9
    END AS Interval_Sort_Order

FROM Purchase_Intervals;

-- Step 7.5.8.2: Validate Customer Second-Purchase View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT s.CustomerID) AS Unique_Customers,

    SUM(CASE WHEN s.Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN s.Customer_Type = 'One-Time'
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    ROUND(AVG(s.Days_To_Second_Purchase), 2)
        AS Average_Days,

    MIN(s.Days_To_Second_Purchase) AS Minimum_Days,

    MAX(s.Days_To_Second_Purchase) AS Maximum_Days,

    SUM(CASE WHEN s.Days_To_Second_Purchase = 0
        THEN 1 ELSE 0 END) AS Same_Day_Customers,

    SUM(CASE WHEN s.Days_To_Second_Purchase < 0
        THEN 1 ELSE 0 END) AS Invalid_Intervals,

    SUM(CASE WHEN s.Purchase_Interval_Segment = 'Unknown'
        THEN 1 ELSE 0 END) AS Unknown_Segments,

    SUM(CASE
        WHEN b.CustomerID IS NULL
            OR s.Customer_Type <> b.Customer_Type
        THEN 1 ELSE 0
    END) AS Classification_Mismatches,

    SUM(CASE
        WHEN NOT (s.First_Purchase_Date
            <=> b.First_Purchase_Date)
        THEN 1 ELSE 0
    END) AS First_Purchase_Date_Mismatches

FROM vw_customer_second_purchase s

LEFT JOIN vw_customer_behaviour b
    ON s.CustomerID = b.CustomerID;
    
-- Step 7.5.8.3: Validate Purchase Interval Segments

SELECT
    Purchase_Interval_Segment,

    Interval_Sort_Order,

    COUNT(*) AS Total_Customers,

    MIN(Days_To_Second_Purchase)
        AS Minimum_Days,

    MAX(Days_To_Second_Purchase)
        AS Maximum_Days,

    ROUND(AVG(Days_To_Second_Purchase), 2)
        AS Average_Days,

    SUM(
        CASE
            WHEN Interval_Sort_Order = 1
                AND Days_To_Second_Purchase = 0
                AND Purchase_Interval_Segment = 'Same Day'
                THEN 0

            WHEN Interval_Sort_Order = 2
                AND Days_To_Second_Purchase BETWEEN 1 AND 7
                AND Purchase_Interval_Segment = 'Within 1 Week'
                THEN 0

            WHEN Interval_Sort_Order = 3
                AND Days_To_Second_Purchase BETWEEN 8 AND 30
                AND Purchase_Interval_Segment = '8-30 Days'
                THEN 0

            WHEN Interval_Sort_Order = 4
                AND Days_To_Second_Purchase BETWEEN 31 AND 60
                AND Purchase_Interval_Segment = '31-60 Days'
                THEN 0

            WHEN Interval_Sort_Order = 5
                AND Days_To_Second_Purchase BETWEEN 61 AND 90
                AND Purchase_Interval_Segment = '61-90 Days'
                THEN 0

            WHEN Interval_Sort_Order = 6
                AND Days_To_Second_Purchase BETWEEN 91 AND 180
                AND Purchase_Interval_Segment = '91-180 Days'
                THEN 0

            WHEN Interval_Sort_Order = 7
                AND Days_To_Second_Purchase >= 181
                AND Purchase_Interval_Segment = 'Over 180 Days'
                THEN 0

            WHEN Interval_Sort_Order = 8
                AND Days_To_Second_Purchase IS NULL
                AND Purchase_Interval_Segment = 'No Second Purchase'
                THEN 0

            ELSE 1
        END
    ) AS Incorrect_Classifications

FROM vw_customer_second_purchase

GROUP BY
    Purchase_Interval_Segment,
    Interval_Sort_Order

ORDER BY Interval_Sort_Order;

-- Step 7.6.1: Rank Customers by Total Revenue

SELECT
    CustomerID,

    Total_Orders,

    Total_Units_Purchased,

    Total_Revenue,

    Average_Order_Value,

    Frequency_Segment,

    ROW_NUMBER() OVER (
        ORDER BY Total_Revenue DESC, CustomerID
    ) AS Customer_Row_Number,

    RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Rank,

    DENSE_RANK() OVER (
        ORDER BY Total_Revenue DESC
    ) AS Revenue_Dense_Rank,

    ROUND(
        Total_Revenue * 100.0 /
        SUM(Total_Revenue) OVER (), 4
    ) AS Revenue_Contribution_Percentage

FROM vw_customer_frequency_segments

ORDER BY Customer_Row_Number

LIMIT 10;

-- Step 7.6.2: Analyse Top 10 Customer Revenue Contribution

WITH Ranked_Customers AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, CustomerID
        ) AS Revenue_Row_Number

    FROM vw_customer_frequency_segments
),

Customer_Groups AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Revenue_Row_Number <= 10
                THEN 'Top 10 Customers'
            ELSE 'Remaining Customers'
        END AS Customer_Group

    FROM Ranked_Customers
)

SELECT
    Customer_Group,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 4
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    ROUND(
        SUM(Total_Revenue) /
        NULLIF(SUM(Total_Orders), 0), 2
    ) AS Average_Order_Value

FROM Customer_Groups

GROUP BY Customer_Group

ORDER BY Total_Revenue DESC;

-- Step 7.6.3.1: Analyse Top 10% and 20% Customer Revenue Contribution

WITH Ranked_Customers AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, CustomerID
        ) AS Revenue_Row_Number,

        COUNT(*) OVER () AS Total_Customer_Count

    FROM vw_customer_frequency_segments
),

Customer_Segmentation AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.10)
                THEN 'Top 10%'

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.20)
                THEN 'Next 10%'

            ELSE 'Remaining 80%'
        END AS Customer_Segment,

        CASE
            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.10)
                THEN 1

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.20)
                THEN 2

            ELSE 3
        END AS Segment_Sort_Order

    FROM Ranked_Customers
)

SELECT
    Customer_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Percentage,

    ROUND(
        SUM(SUM(Total_Revenue)) OVER (
            ORDER BY Segment_Sort_Order
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Cumulative_Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    ROUND(
        SUM(Total_Revenue) /
        NULLIF(SUM(Total_Orders), 0), 2
    ) AS Average_Order_Value

FROM Customer_Segmentation

GROUP BY
    Customer_Segment,
    Segment_Sort_Order

ORDER BY Segment_Sort_Order;

-- Step 7.6.4.2: Calculate Customer Revenue Pareto Threshold

WITH Ranked_Customers AS
(
    SELECT
        CustomerID,
        Total_Revenue,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, CustomerID
        ) AS Revenue_Row_Number,

        COUNT(*) OVER () AS Total_Customers,

        SUM(Total_Revenue) OVER ()
            AS Overall_Revenue,

        SUM(Total_Revenue) OVER (
            ORDER BY Total_Revenue DESC, CustomerID
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS Cumulative_Revenue

    FROM vw_customer_frequency_segments
),

Pareto_Analysis AS
(
    SELECT
        *,

        Cumulative_Revenue * 100.0 /
        NULLIF(Overall_Revenue, 0)
            AS Cumulative_Revenue_Percentage

    FROM Ranked_Customers
)

SELECT
    Total_Customers,

    Revenue_Row_Number AS Customers_For_80_Percent,

    ROUND(
        Revenue_Row_Number * 100.0 /
        Total_Customers, 2
    ) AS Customer_Percentage,

    ROUND(Cumulative_Revenue, 2)
        AS Revenue_Generated,

    ROUND(Cumulative_Revenue_Percentage, 4)
        AS Actual_Revenue_Percentage,

    Total_Customers - Revenue_Row_Number
        AS Remaining_Customers,

    ROUND(
        Overall_Revenue - Cumulative_Revenue, 2
    ) AS Remaining_Revenue,

    ROUND(
        100 - Cumulative_Revenue_Percentage, 4
    ) AS Remaining_Revenue_Percentage

FROM Pareto_Analysis

WHERE Cumulative_Revenue_Percentage >= 80

ORDER BY Revenue_Row_Number

LIMIT 1;

-- Step 7.6.5.2: Analyse Customer Value Segments Based on Revenue

WITH Ranked_Customers AS
(
    SELECT
        CustomerID,
        Total_Orders,
        Total_Revenue,
        Customer_Type,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, CustomerID
        ) AS Revenue_Row_Number,

        COUNT(*) OVER () AS Total_Customer_Count

    FROM vw_customer_frequency_segments
),

Value_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.10)
                THEN 'Platinum'

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.20)
                THEN 'Gold'

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.50)
                THEN 'Silver'

            ELSE 'Bronze'
        END AS Customer_Value_Segment,

        CASE
            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.10)
                THEN 1

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.20)
                THEN 2

            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.50)
                THEN 3

            ELSE 4
        END AS Value_Sort_Order

    FROM Ranked_Customers
)

SELECT
    Customer_Value_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    MIN(Total_Revenue) AS Minimum_Revenue,

    MAX(Total_Revenue) AS Maximum_Revenue,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    ROUND(
        SUM(CASE WHEN Customer_Type = 'Repeat'
            THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*), 2
    ) AS Repeat_Customer_Rate

FROM Value_Segmentation

GROUP BY
    Customer_Value_Segment,
    Value_Sort_Order

ORDER BY Value_Sort_Order;

-- Step 7.6.7.1: Create Customer Value Segmentation View

CREATE OR REPLACE VIEW vw_customer_value_segments AS

WITH Ranked_Customers AS
(
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY Total_Revenue DESC, CustomerID
        ) AS Revenue_Row_Number,

        RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Rank,

        DENSE_RANK() OVER (
            ORDER BY Total_Revenue DESC
        ) AS Revenue_Dense_Rank,

        COUNT(*) OVER () AS Total_Customer_Count,

        SUM(Total_Revenue) OVER ()
            AS Overall_Revenue,

        SUM(Total_Revenue) OVER (
            ORDER BY Total_Revenue DESC, CustomerID
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS Cumulative_Revenue

    FROM vw_customer_frequency_segments
)

SELECT
    *,

    ROUND(
        Total_Revenue * 100.0 /
        NULLIF(Overall_Revenue, 0), 4
    ) AS Revenue_Contribution_Percentage,

    ROUND(
        Revenue_Row_Number * 100.0 /
        Total_Customer_Count, 4
    ) AS Cumulative_Customer_Percentage,

    ROUND(
        Cumulative_Revenue * 100.0 /
        NULLIF(Overall_Revenue, 0), 4
    ) AS Cumulative_Revenue_Percentage,

    CASE
        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.10)
            THEN 'Platinum'

        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.20)
            THEN 'Gold'

        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.50)
            THEN 'Silver'

        ELSE 'Bronze'
    END AS Customer_Value_Segment,

    CASE
        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.10)
            THEN 1

        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.20)
            THEN 2

        WHEN Revenue_Row_Number <=
            CEIL(Total_Customer_Count * 0.50)
            THEN 3

        ELSE 4
    END AS Value_Sort_Order

FROM Ranked_Customers;

-- Step 7.6.8.1: Validate Overall Customer Value Segmentation Metrics

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    COUNT(DISTINCT Revenue_Row_Number)
        AS Unique_Row_Numbers,

    MIN(Revenue_Row_Number)
        AS Minimum_Row_Number,

    MAX(Revenue_Row_Number)
        AS Maximum_Row_Number,

    MAX(Cumulative_Customer_Percentage)
        AS Final_Customer_Percentage,

    MAX(Cumulative_Revenue_Percentage)
        AS Final_Revenue_Percentage,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END)
        AS Repeat_Customers,

    SUM(CASE
        WHEN Customer_Value_Segment IS NULL
            OR Customer_Value_Segment NOT IN
            ('Platinum', 'Gold', 'Silver', 'Bronze')
        THEN 1 ELSE 0
    END) AS Invalid_Value_Segments,

    SUM(CASE WHEN Total_Revenue <= 0
        THEN 1 ELSE 0 END)
        AS Invalid_Revenue_Records

FROM vw_customer_value_segments;

-- Step 7.6.8.2: Validate Individual Customer Value Segments

SELECT
    Customer_Value_Segment,

    Value_Sort_Order,

    COUNT(*) AS Total_Customers,

    MIN(Revenue_Row_Number) AS Minimum_Row_Number,

    MAX(Revenue_Row_Number) AS Maximum_Row_Number,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    MIN(Total_Revenue) AS Minimum_Revenue,

    MAX(Total_Revenue) AS Maximum_Revenue,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(
        CASE
            WHEN Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.10)
                AND Customer_Value_Segment = 'Platinum'
                AND Value_Sort_Order = 1
                THEN 0

            WHEN Revenue_Row_Number >
                CEIL(Total_Customer_Count * 0.10)
                AND Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.20)
                AND Customer_Value_Segment = 'Gold'
                AND Value_Sort_Order = 2
                THEN 0

            WHEN Revenue_Row_Number >
                CEIL(Total_Customer_Count * 0.20)
                AND Revenue_Row_Number <=
                CEIL(Total_Customer_Count * 0.50)
                AND Customer_Value_Segment = 'Silver'
                AND Value_Sort_Order = 3
                THEN 0

            WHEN Revenue_Row_Number >
                CEIL(Total_Customer_Count * 0.50)
                AND Customer_Value_Segment = 'Bronze'
                AND Value_Sort_Order = 4
                THEN 0

            ELSE 1
        END
    ) AS Incorrect_Classifications

FROM vw_customer_value_segments

GROUP BY
    Customer_Value_Segment,
    Value_Sort_Order

ORDER BY Value_Sort_Order;

-- Step 7.6.8.3: Validate Revenue Rankings and Pareto Threshold

WITH Ranking_Validation AS
(
    SELECT
        *,

        LAG(Total_Revenue) OVER (
            ORDER BY Revenue_Row_Number
        ) AS Previous_Customer_Revenue,

        LAG(Cumulative_Revenue) OVER (
            ORDER BY Revenue_Row_Number
        ) AS Previous_Cumulative_Revenue

    FROM vw_customer_value_segments
)

SELECT
    ROUND(SUM(CASE
        WHEN Revenue_Row_Number <= 10
        THEN Total_Revenue ELSE 0
    END), 2) AS Top_10_Customer_Revenue,

    MAX(CASE
        WHEN Revenue_Row_Number = 434
        THEN Cumulative_Revenue_Percentage
    END) AS Top_10_Percent_Revenue_Share,

    MAX(CASE
        WHEN Revenue_Row_Number = 868
        THEN Cumulative_Revenue_Percentage
    END) AS Top_20_Percent_Revenue_Share,

    MIN(CASE
        WHEN Cumulative_Revenue >= Overall_Revenue * 0.80
        THEN Revenue_Row_Number
    END) AS Customers_For_80_Percent,

    MAX(CASE
        WHEN Revenue_Row_Number = 1129
        THEN Cumulative_Revenue_Percentage
    END) AS Revenue_Share_Before_Threshold,

    MAX(CASE
        WHEN Revenue_Row_Number = 1130
        THEN Cumulative_Revenue_Percentage
    END) AS Revenue_Share_At_Threshold,

    SUM(CASE
        WHEN Total_Revenue > Previous_Customer_Revenue
        THEN 1 ELSE 0
    END) AS Incorrect_Revenue_Rankings,

    SUM(CASE
        WHEN Cumulative_Revenue < Previous_Cumulative_Revenue
        THEN 1 ELSE 0
    END) AS Incorrect_Cumulative_Revenue

FROM Ranking_Validation;

-- Step 7.7.1.1: Determine Customer Recency Analysis Reference Date

SELECT
    MIN(Order_Date) AS Dataset_Start_Date,

    MAX(Order_Date) AS Dataset_End_Date,

    DATE_ADD(
        MAX(Order_Date),
        INTERVAL 1 DAY
    ) AS Analysis_Reference_Date,

    DATEDIFF(
        MAX(Order_Date),
        MIN(Order_Date)
    ) + 1 AS Observation_Period_Days

FROM vw_sales_transactions;

-- Step 7.7.2.1: Calculate Customer-Level Recency

WITH Reference_Date AS
(
    SELECT
        DATE_ADD(
            MAX(Order_Date),
            INTERVAL 1 DAY
        ) AS Analysis_Reference_Date

    FROM vw_sales_transactions
)

SELECT
    C.CustomerID,

    C.First_Purchase_Date,

    C.Last_Purchase_Date,

    R.Analysis_Reference_Date,

    DATEDIFF(
        R.Analysis_Reference_Date,
        C.Last_Purchase_Date
    ) AS Recency_Days,

    C.Total_Orders,

    C.Total_Revenue,

    C.Customer_Type,

    C.Frequency_Segment,

    C.Customer_Value_Segment

FROM vw_customer_value_segments AS C

CROSS JOIN Reference_Date AS R

ORDER BY C.CustomerID

LIMIT 20;

-- Step 7.7.3.1: Calculate Overall Customer Recency KPIs

WITH Reference_Date AS
(
    SELECT
        DATE_ADD(
            MAX(Order_Date),
            INTERVAL 1 DAY
        ) AS Analysis_Reference_Date

    FROM vw_sales_transactions
),

Customer_Recency AS
(
    SELECT
        C.CustomerID,

        C.Customer_Type,

        DATEDIFF(
            R.Analysis_Reference_Date,
            C.Last_Purchase_Date
        ) AS Recency_Days

    FROM vw_customer_value_segments AS C

    CROSS JOIN Reference_Date AS R
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency_Days,

    MIN(Recency_Days)
        AS Minimum_Recency_Days,

    MAX(Recency_Days)
        AS Maximum_Recency_Days,

    ROUND(STDDEV_POP(Recency_Days), 2)
        AS Recency_Standard_Deviation,

    ROUND(AVG(CASE
        WHEN Customer_Type = 'Repeat'
        THEN Recency_Days
    END), 2) AS Repeat_Customer_Avg_Recency,

    ROUND(AVG(CASE
        WHEN Customer_Type = 'One-Time'
        THEN Recency_Days
    END), 2) AS One_Time_Customer_Avg_Recency,

    SUM(CASE WHEN Recency_Days <= 0
        THEN 1 ELSE 0 END)
        AS Non_Positive_Recency_Records,

    SUM(CASE WHEN Recency_Days IS NULL
        THEN 1 ELSE 0 END)
        AS Missing_Recency_Records,

    SUM(CASE WHEN Recency_Days > 374
        THEN 1 ELSE 0 END)
        AS Out_Of_Range_Recency_Records

FROM Customer_Recency;

-- Step 7.7.5.1: Analyse Customer Recency Segment Performance

WITH Reference_Date AS
(
    SELECT
        DATE_ADD(
            MAX(Order_Date),
            INTERVAL 1 DAY
        ) AS Analysis_Reference_Date

    FROM vw_sales_transactions
),

Customer_Recency AS
(
    SELECT
        C.CustomerID,
        C.Total_Orders,
        C.Total_Revenue,
        C.Customer_Type,

        DATEDIFF(
            R.Analysis_Reference_Date,
            C.Last_Purchase_Date
        ) AS Recency_Days

    FROM vw_customer_value_segments AS C

    CROSS JOIN Reference_Date AS R
),

Recency_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 30
                THEN 'Highly Active'

            WHEN Recency_Days BETWEEN 31 AND 60
                THEN 'Active'

            WHEN Recency_Days BETWEEN 61 AND 90
                THEN 'Moderately Active'

            WHEN Recency_Days BETWEEN 91 AND 180
                THEN 'At Risk'

            WHEN Recency_Days BETWEEN 181 AND 270
                THEN 'Inactive'

            WHEN Recency_Days >= 271
                THEN 'Highly Inactive'

            ELSE 'Unknown'
        END AS Recency_Segment,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 30 THEN 1
            WHEN Recency_Days BETWEEN 31 AND 60 THEN 2
            WHEN Recency_Days BETWEEN 61 AND 90 THEN 3
            WHEN Recency_Days BETWEEN 91 AND 180 THEN 4
            WHEN Recency_Days BETWEEN 181 AND 270 THEN 5
            WHEN Recency_Days >= 271 THEN 6
            ELSE 7
        END AS Recency_Sort_Order

    FROM Customer_Recency
)

SELECT
    Recency_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency_Days,

    MIN(Recency_Days) AS Minimum_Recency,

    MAX(Recency_Days) AS Maximum_Recency,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END)
        AS Repeat_Customers,

    ROUND(
        SUM(CASE WHEN Customer_Type = 'Repeat'
            THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*), 2
    ) AS Repeat_Customer_Rate

FROM Recency_Segmentation

GROUP BY
    Recency_Segment,
    Recency_Sort_Order

ORDER BY Recency_Sort_Order;

-- Step 7.7.6.1: Analyse Recency Across Customer Value Segments

WITH Reference_Date AS
(
    SELECT
        DATE_ADD(
            MAX(Order_Date),
            INTERVAL 1 DAY
        ) AS Analysis_Reference_Date

    FROM vw_sales_transactions
),

Customer_Recency AS
(
    SELECT
        C.CustomerID,
        C.Customer_Value_Segment,
        C.Value_Sort_Order,
        C.Total_Revenue,

        DATEDIFF(
            R.Analysis_Reference_Date,
            C.Last_Purchase_Date
        ) AS Recency_Days

    FROM vw_customer_value_segments AS C

    CROSS JOIN Reference_Date AS R
)

SELECT
    Customer_Value_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency_Days,

    SUM(CASE WHEN Recency_Days BETWEEN 1 AND 30
        THEN 1 ELSE 0 END) AS Highly_Active_Customers,

    SUM(CASE WHEN Recency_Days BETWEEN 31 AND 60
        THEN 1 ELSE 0 END) AS Active_Customers,

    SUM(CASE WHEN Recency_Days BETWEEN 61 AND 90
        THEN 1 ELSE 0 END) AS Moderately_Active_Customers,

    SUM(CASE WHEN Recency_Days BETWEEN 91 AND 180
        THEN 1 ELSE 0 END) AS At_Risk_Customers,

    SUM(CASE WHEN Recency_Days BETWEEN 181 AND 270
        THEN 1 ELSE 0 END) AS Inactive_Customers,

    SUM(CASE WHEN Recency_Days >= 271
        THEN 1 ELSE 0 END) AS Highly_Inactive_Customers,

    SUM(CASE WHEN Recency_Days > 90
        THEN 1 ELSE 0 END) AS Customers_Over_90_Days,

    ROUND(
        SUM(CASE WHEN Recency_Days > 90
            THEN 1 ELSE 0 END) * 100.0 /
        COUNT(*), 2
    ) AS Customers_Over_90_Days_Percentage,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(SUM(CASE WHEN Recency_Days > 90
        THEN Total_Revenue ELSE 0 END), 2)
        AS Revenue_From_Customers_Over_90_Days

FROM Customer_Recency

GROUP BY
    Customer_Value_Segment,
    Value_Sort_Order

ORDER BY Value_Sort_Order;

-- Step 7.7.8.1: Create Customer Recency Segmentation View

CREATE OR REPLACE VIEW vw_customer_recency AS

WITH Reference_Date AS
(
    SELECT
        DATE_ADD(
            MAX(Order_Date),
            INTERVAL 1 DAY
        ) AS Analysis_Reference_Date

    FROM vw_sales_transactions
),

Customer_Recency AS
(
    SELECT
        C.*,

        R.Analysis_Reference_Date,

        DATEDIFF(
            R.Analysis_Reference_Date,
            C.Last_Purchase_Date
        ) AS Recency_Days

    FROM vw_customer_value_segments AS C

    CROSS JOIN Reference_Date AS R
)

SELECT
    *,

    CASE
        WHEN Recency_Days BETWEEN 1 AND 30
            THEN 'Highly Active'

        WHEN Recency_Days BETWEEN 31 AND 60
            THEN 'Active'

        WHEN Recency_Days BETWEEN 61 AND 90
            THEN 'Moderately Active'

        WHEN Recency_Days BETWEEN 91 AND 180
            THEN 'At Risk'

        WHEN Recency_Days BETWEEN 181 AND 270
            THEN 'Inactive'

        WHEN Recency_Days >= 271
            THEN 'Highly Inactive'

        ELSE 'Unknown'
    END AS Recency_Segment,

    CASE
        WHEN Recency_Days BETWEEN 1 AND 30 THEN 1
        WHEN Recency_Days BETWEEN 31 AND 60 THEN 2
        WHEN Recency_Days BETWEEN 61 AND 90 THEN 3
        WHEN Recency_Days BETWEEN 91 AND 180 THEN 4
        WHEN Recency_Days BETWEEN 181 AND 270 THEN 5
        WHEN Recency_Days >= 271 THEN 6
        ELSE 7
    END AS Recency_Sort_Order

FROM Customer_Recency;

-- Step 7.7.9.1: Validate Overall Customer Recency Metrics

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    COUNT(DISTINCT Analysis_Reference_Date)
        AS Unique_Reference_Dates,

    MIN(Analysis_Reference_Date)
        AS Analysis_Reference_Date,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency_Days,

    MIN(Recency_Days)
        AS Minimum_Recency_Days,

    MAX(Recency_Days)
        AS Maximum_Recency_Days,

    ROUND(STDDEV_POP(Recency_Days), 2)
        AS Recency_Standard_Deviation,

    SUM(CASE
        WHEN Recency_Days IS NULL
            OR Recency_Days <= 0
            OR Recency_Days > 374
        THEN 1 ELSE 0
    END) AS Invalid_Recency_Records,

    SUM(CASE
        WHEN Recency_Segment IS NULL
            OR Recency_Segment NOT IN
            (
                'Highly Active',
                'Active',
                'Moderately Active',
                'At Risk',
                'Inactive',
                'Highly Inactive'
            )
        THEN 1 ELSE 0
    END) AS Invalid_Recency_Segments,

    SUM(CASE
        WHEN Recency_Days IS NULL
            OR Last_Purchase_Date IS NULL
            OR Analysis_Reference_Date IS NULL
            OR Recency_Days <> DATEDIFF(
                Analysis_Reference_Date,
                Last_Purchase_Date
            )
        THEN 1 ELSE 0
    END) AS Incorrect_Recency_Calculations,

    SUM(CASE
        WHEN Recency_Days > 90
        THEN 1 ELSE 0
    END) AS Customers_Over_90_Days,

    ROUND(SUM(CASE
        WHEN Recency_Days > 90
        THEN Total_Revenue ELSE 0
    END), 2) AS Revenue_From_Customers_Over_90_Days

FROM vw_customer_recency;

-- Step 7.7.9.2: Validate Individual Customer Recency Segments

SELECT
    Recency_Segment,

    Recency_Sort_Order,

    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    MIN(Recency_Days) AS Minimum_Recency,

    MAX(Recency_Days) AS Maximum_Recency,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END)
        AS Repeat_Customers,

    SUM(
        CASE
            WHEN Recency_Days BETWEEN 1 AND 30
                AND Recency_Segment = 'Highly Active'
                AND Recency_Sort_Order = 1
                THEN 0

            WHEN Recency_Days BETWEEN 31 AND 60
                AND Recency_Segment = 'Active'
                AND Recency_Sort_Order = 2
                THEN 0

            WHEN Recency_Days BETWEEN 61 AND 90
                AND Recency_Segment = 'Moderately Active'
                AND Recency_Sort_Order = 3
                THEN 0

            WHEN Recency_Days BETWEEN 91 AND 180
                AND Recency_Segment = 'At Risk'
                AND Recency_Sort_Order = 4
                THEN 0

            WHEN Recency_Days BETWEEN 181 AND 270
                AND Recency_Segment = 'Inactive'
                AND Recency_Sort_Order = 5
                THEN 0

            WHEN Recency_Days BETWEEN 271 AND 374
                AND Recency_Segment = 'Highly Inactive'
                AND Recency_Sort_Order = 6
                THEN 0

            ELSE 1
        END
    ) AS Incorrect_Classifications

FROM vw_customer_recency

GROUP BY
    Recency_Segment,
    Recency_Sort_Order

ORDER BY Recency_Sort_Order;

-- Step 7.7.9.3: Validate Customer Value and Recency Reconciliation

WITH Original_Value_Summary AS
(
    SELECT
        Customer_Value_Segment,
        COUNT(*) AS Total_Customers,
        SUM(Total_Orders) AS Total_Orders,
        ROUND(SUM(Total_Revenue), 2) AS Total_Revenue

    FROM vw_customer_value_segments

    GROUP BY Customer_Value_Segment
),

Recency_Value_Summary AS
(
    SELECT
        Customer_Value_Segment,
        Value_Sort_Order,

        COUNT(*) AS Total_Customers,

        SUM(Total_Orders) AS Total_Orders,

        ROUND(SUM(Total_Revenue), 2)
            AS Total_Revenue,

        SUM(CASE WHEN Recency_Days <= 90
            THEN 1 ELSE 0 END)
            AS Customers_Within_90_Days,

        SUM(CASE WHEN Recency_Days > 90
            THEN 1 ELSE 0 END)
            AS Customers_Over_90_Days,

        ROUND(SUM(CASE WHEN Recency_Days <= 90
            THEN Total_Revenue ELSE 0 END), 2)
            AS Revenue_Within_90_Days,

        ROUND(SUM(CASE WHEN Recency_Days > 90
            THEN Total_Revenue ELSE 0 END), 2)
            AS Revenue_Over_90_Days

    FROM vw_customer_recency

    GROUP BY
        Customer_Value_Segment,
        Value_Sort_Order
)

SELECT
    R.Customer_Value_Segment,

    R.Total_Customers,

    R.Customers_Within_90_Days,

    R.Customers_Over_90_Days,

    R.Total_Orders,

    R.Total_Revenue,

    R.Revenue_Within_90_Days,

    R.Revenue_Over_90_Days,

    R.Total_Customers - O.Total_Customers
        AS Customer_Difference,

    R.Total_Orders - O.Total_Orders
        AS Order_Difference,

    ROUND(R.Total_Revenue - O.Total_Revenue, 2)
        AS Revenue_Difference,

    CASE
        WHEN R.Total_Customers = O.Total_Customers
            AND R.Total_Orders = O.Total_Orders
            AND R.Total_Revenue = O.Total_Revenue
            AND R.Total_Customers =
                R.Customers_Within_90_Days +
                R.Customers_Over_90_Days
            AND R.Total_Revenue =
                R.Revenue_Within_90_Days +
                R.Revenue_Over_90_Days
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Recency_Value_Summary AS R

LEFT JOIN Original_Value_Summary AS O
    ON R.Customer_Value_Segment =
       O.Customer_Value_Segment

ORDER BY R.Value_Sort_Order;

-- Step 7.8.2.1: Validate RFM Input Metrics

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    MIN(Recency_Days) AS Minimum_Recency,

    MAX(Recency_Days) AS Maximum_Recency,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    MIN(Total_Orders) AS Minimum_Frequency,

    MAX(Total_Orders) AS Maximum_Frequency,

    ROUND(AVG(Total_Orders), 2)
        AS Average_Frequency,

    SUM(Total_Orders) AS Total_Orders,

    MIN(Total_Revenue) AS Minimum_Monetary,

    MAX(Total_Revenue) AS Maximum_Monetary,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Monetary,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Monetary,

    SUM(CASE
        WHEN Recency_Days IS NULL
            OR Recency_Days <= 0
            OR Recency_Days > 374
        THEN 1 ELSE 0
    END) AS Invalid_Recency,

    SUM(CASE
        WHEN Total_Orders IS NULL
            OR Total_Orders <= 0
        THEN 1 ELSE 0
    END) AS Invalid_Frequency,

    SUM(CASE
        WHEN Total_Revenue IS NULL
            OR Total_Revenue <= 0
        THEN 1 ELSE 0
    END) AS Invalid_Monetary,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers

FROM vw_customer_recency;

-- Step 7.8.3.1: Analyse Statistical Distribution of RFM Metrics

WITH RFM_Ranked AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CUME_DIST() OVER (
            ORDER BY Recency_Days
        ) AS Recency_Distribution,

        CUME_DIST() OVER (
            ORDER BY Total_Orders
        ) AS Frequency_Distribution,

        CUME_DIST() OVER (
            ORDER BY Total_Revenue
        ) AS Monetary_Distribution

    FROM vw_customer_recency
)

SELECT
    'Recency' AS RFM_Metric,

    MIN(Recency_Days) AS Minimum_Value,

    MAX(Recency_Days) AS Maximum_Value,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Value,

    ROUND(STDDEV_POP(Recency_Days), 2)
        AS Standard_Deviation,

    MIN(CASE WHEN Recency_Distribution >= 0.20
        THEN Recency_Days END) AS P20,

    MIN(CASE WHEN Recency_Distribution >= 0.40
        THEN Recency_Days END) AS P40,

    MIN(CASE WHEN Recency_Distribution >= 0.50
        THEN Recency_Days END) AS P50,

    MIN(CASE WHEN Recency_Distribution >= 0.60
        THEN Recency_Days END) AS P60,

    MIN(CASE WHEN Recency_Distribution >= 0.80
        THEN Recency_Days END) AS P80

FROM RFM_Ranked

UNION ALL

SELECT
    'Frequency',

    MIN(Total_Orders),

    MAX(Total_Orders),

    ROUND(AVG(Total_Orders), 2),

    ROUND(STDDEV_POP(Total_Orders), 2),

    MIN(CASE WHEN Frequency_Distribution >= 0.20
        THEN Total_Orders END),

    MIN(CASE WHEN Frequency_Distribution >= 0.40
        THEN Total_Orders END),

    MIN(CASE WHEN Frequency_Distribution >= 0.50
        THEN Total_Orders END),

    MIN(CASE WHEN Frequency_Distribution >= 0.60
        THEN Total_Orders END),

    MIN(CASE WHEN Frequency_Distribution >= 0.80
        THEN Total_Orders END)

FROM RFM_Ranked

UNION ALL

SELECT
    'Monetary',

    MIN(Total_Revenue),

    MAX(Total_Revenue),

    ROUND(AVG(Total_Revenue), 2),

    ROUND(STDDEV_POP(Total_Revenue), 2),

    MIN(CASE WHEN Monetary_Distribution >= 0.20
        THEN Total_Revenue END),

    MIN(CASE WHEN Monetary_Distribution >= 0.40
        THEN Total_Revenue END),

    MIN(CASE WHEN Monetary_Distribution >= 0.50
        THEN Total_Revenue END),

    MIN(CASE WHEN Monetary_Distribution >= 0.60
        THEN Total_Revenue END),

    MIN(CASE WHEN Monetary_Distribution >= 0.80
        THEN Total_Revenue END)

FROM RFM_Ranked;

-- Step 7.8.4.2: Calculate Individual RFM Customer Scores

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
)

SELECT
    CustomerID,
    Recency_Days,
    Total_Orders,
    Total_Revenue,
    R_Score,
    F_Score,
    M_Score

FROM RFM_Scores

ORDER BY CustomerID

LIMIT 20;

-- Step 7.8.5.1: Validate Overall RFM Customer Scores

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers,

    MIN(R_Score) AS Minimum_R_Score,
    MAX(R_Score) AS Maximum_R_Score,

    MIN(F_Score) AS Minimum_F_Score,
    MAX(F_Score) AS Maximum_F_Score,

    MIN(M_Score) AS Minimum_M_Score,
    MAX(M_Score) AS Maximum_M_Score,

    COUNT(DISTINCT R_Score) AS Distinct_R_Scores,
    COUNT(DISTINCT F_Score) AS Distinct_F_Scores,
    COUNT(DISTINCT M_Score) AS Distinct_M_Scores,

    SUM(CASE
        WHEN R_Score IS NULL
            OR R_Score NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0
    END) AS Invalid_R_Scores,

    SUM(CASE
        WHEN F_Score IS NULL
            OR F_Score NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0
    END) AS Invalid_F_Scores,

    SUM(CASE
        WHEN M_Score IS NULL
            OR M_Score NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0
    END) AS Invalid_M_Scores,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency

FROM RFM_Scores;

-- Step 7.8.5.2: Analyse Individual RFM Score Distribution

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

RFM_Distribution AS
(
    SELECT
        'Recency' AS RFM_Metric,
        1 AS Metric_Sort_Order,
        R_Score AS Score,
        Recency_Days AS Metric_Value

    FROM RFM_Scores

    UNION ALL

    SELECT
        'Frequency',
        2,
        F_Score,
        Total_Orders

    FROM RFM_Scores

    UNION ALL

    SELECT
        'Monetary',
        3,
        M_Score,
        Total_Revenue

    FROM RFM_Scores
)

SELECT
    RFM_Metric,

    Score,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY RFM_Metric
        ), 2
    ) AS Customer_Percentage,

    MIN(Metric_Value) AS Minimum_Value,

    MAX(Metric_Value) AS Maximum_Value,

    ROUND(AVG(Metric_Value), 2)
        AS Average_Value

FROM RFM_Distribution

GROUP BY
    RFM_Metric,
    Metric_Sort_Order,
    Score

ORDER BY
    Metric_Sort_Order,
    Score DESC;
    
-- Step 7.8.5.3: Validate RFM Tied-Value Scoring Consistency

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Metric_Scores AS
(
    SELECT
        'Recency' AS RFM_Metric,
        Recency_Days AS Metric_Value,
        R_Score AS Score

    FROM RFM_Scores

    UNION ALL

    SELECT
        'Frequency',
        Total_Orders,
        F_Score

    FROM RFM_Scores

    UNION ALL

    SELECT
        'Monetary',
        Total_Revenue,
        M_Score

    FROM RFM_Scores
),

Value_Level_Validation AS
(
    SELECT
        RFM_Metric,
        Metric_Value,

        COUNT(*) AS Total_Customers,

        COUNT(DISTINCT Score)
            AS Distinct_Scores,

        SUM(CASE WHEN Score IS NULL
            THEN 1 ELSE 0 END)
            AS Missing_Scores

    FROM Metric_Scores

    GROUP BY
        RFM_Metric,
        Metric_Value
)

SELECT
    RFM_Metric,

    COUNT(*) AS Unique_Metric_Values,

    SUM(Total_Customers) AS Total_Customers,

    SUM(CASE WHEN Total_Customers > 1
        THEN 1 ELSE 0 END)
        AS Tied_Value_Groups,

    SUM(CASE WHEN Total_Customers > 1
        THEN Total_Customers ELSE 0 END)
        AS Customers_With_Tied_Values,

    SUM(CASE WHEN Distinct_Scores <> 1
        OR Missing_Scores > 0
        THEN 1 ELSE 0 END)
        AS Inconsistent_Value_Groups,

    SUM(CASE WHEN Distinct_Scores <> 1
        OR Missing_Scores > 0
        THEN Total_Customers ELSE 0 END)
        AS Customers_With_Inconsistent_Scores,

    CASE
        WHEN SUM(CASE
            WHEN Distinct_Scores <> 1
                OR Missing_Scores > 0
            THEN 1 ELSE 0 END) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Value_Level_Validation

GROUP BY RFM_Metric

ORDER BY FIELD(
    RFM_Metric,
    'Recency',
    'Frequency',
    'Monetary'
);

-- Step 7.8.6.1: Calculate Combined RFM Scores and RFM Codes

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
)

SELECT
    CustomerID,
    Recency_Days,
    Total_Orders,
    Total_Revenue,

    R_Score,
    F_Score,
    M_Score,

    R_Score + F_Score + M_Score
        AS Combined_RFM_Score,

    CONCAT(R_Score, F_Score, M_Score)
        AS RFM_Code

FROM RFM_Scores

ORDER BY CustomerID

LIMIT 20;

-- Step 7.8.6.2: Validate Combined RFM Scores and Codes

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Combined_RFM AS
(
    SELECT
        *,

        R_Score + F_Score + M_Score
            AS Combined_RFM_Score,

        CONCAT(R_Score, F_Score, M_Score)
            AS RFM_Code

    FROM RFM_Scores
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    MIN(Combined_RFM_Score)
        AS Minimum_Combined_Score,

    MAX(Combined_RFM_Score)
        AS Maximum_Combined_Score,

    ROUND(AVG(Combined_RFM_Score), 2)
        AS Average_Combined_Score,

    COUNT(DISTINCT Combined_RFM_Score)
        AS Distinct_Combined_Scores,

    COUNT(DISTINCT RFM_Code)
        AS Distinct_RFM_Codes,

    125 - COUNT(DISTINCT RFM_Code)
        AS Unobserved_RFM_Codes,

    ROUND(
        COUNT(DISTINCT RFM_Code) * 100.0 / 125,
        2
    ) AS RFM_Code_Coverage_Percentage,

    SUM(CASE WHEN RFM_Code = '555'
        THEN 1 ELSE 0 END)
        AS Customers_With_555,

    SUM(CASE WHEN RFM_Code = '111'
        THEN 1 ELSE 0 END)
        AS Customers_With_111,

    SUM(CASE
        WHEN Combined_RFM_Score IS NULL
            OR Combined_RFM_Score NOT BETWEEN 3 AND 15
        THEN 1 ELSE 0
    END) AS Invalid_Combined_Scores,

    SUM(CASE
        WHEN RFM_Code IS NULL
            OR RFM_Code NOT REGEXP '^[1-5]{3}$'
        THEN 1 ELSE 0
    END) AS Invalid_RFM_Codes,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue

FROM Combined_RFM;

-- Step 7.8.8.1: Assign Customers to RFM Business Segments

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Combined_RFM AS
(
    SELECT
        *,

        R_Score + F_Score + M_Score
            AS Combined_RFM_Score,

        CONCAT(R_Score, F_Score, M_Score)
            AS RFM_Code

    FROM RFM_Scores
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM Combined_RFM
)

SELECT
    *

FROM RFM_Segmentation

ORDER BY CustomerID

LIMIT 20;

-- Step 7.8.8.2: Validate Overall RFM Customer Segmentation

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Combined_RFM AS
(
    SELECT
        *,

        R_Score + F_Score + M_Score
            AS Combined_RFM_Score,

        CONCAT(R_Score, F_Score, M_Score)
            AS RFM_Code

    FROM RFM_Scores
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM Combined_RFM
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customers,

    COUNT(DISTINCT RFM_Segment)
        AS Distinct_Segments,

    SUM(CASE WHEN RFM_Segment = 'Unknown'
        THEN 1 ELSE 0 END)
        AS Unknown_Customers,

    SUM(CASE WHEN RFM_Segment IS NULL
        THEN 1 ELSE 0 END)
        AS Missing_Segments,

    SUM(CASE
        WHEN RFM_Segment IS NULL
            OR RFM_Segment NOT IN
            (
                'Champions',
                'Loyal Customers',
                'Potential Loyalists',
                'New Customers',
                'Promising Customers',
                'Need Attention',
                'Cannot Lose Them',
                'At Risk',
                'Hibernating',
                'Lost Customers'
            )
        THEN 1 ELSE 0
    END) AS Invalid_Segments,

    COUNT(DISTINCT RFM_Code)
        AS Distinct_RFM_Codes,

    MIN(Combined_RFM_Score)
        AS Minimum_RFM_Score,

    MAX(Combined_RFM_Score)
        AS Maximum_RFM_Score,

    ROUND(AVG(Combined_RFM_Score), 2)
        AS Average_RFM_Score,

    SUM(Total_Orders)
        AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency

FROM RFM_Segmentation;

-- Step 7.8.9.1: Analyse RFM Segment Distribution and Revenue Contribution

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM RFM_Scores
)

SELECT
    RFM_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(
        SUM(Total_Orders) * 100.0 /
        SUM(SUM(Total_Orders)) OVER (), 2
    ) AS Order_Contribution_Percentage,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Contribution_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    ROUND(AVG(Total_Orders), 2)
        AS Average_Orders_Per_Customer,

    ROUND(
        SUM(Total_Revenue) /
        NULLIF(SUM(Total_Orders), 0), 2
    ) AS Average_Order_Value,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency

FROM RFM_Segmentation

GROUP BY RFM_Segment

ORDER BY Total_Revenue DESC;

-- Step 7.8.9.2: Analyse RFM Segment Engagement and Repeat Purchase Behaviour

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,
        Customer_Active_Days,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM RFM_Scores
)

SELECT
    RFM_Segment,

    COUNT(*) AS Total_Customers,

    SUM(CASE WHEN Total_Orders >= 2
        THEN 1 ELSE 0 END)
        AS Repeat_Customers,

    SUM(CASE WHEN Total_Orders = 1
        THEN 1 ELSE 0 END)
        AS One_Time_Customers,

    ROUND(
        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS Repeat_Purchase_Rate,

    ROUND(AVG(Total_Orders), 2)
        AS Average_Purchase_Frequency,

    ROUND(AVG(Customer_Active_Days), 2)
        AS Average_Customer_Active_Days,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    ROUND(SUM(CASE WHEN Total_Orders >= 2
        THEN Total_Revenue ELSE 0 END), 2)
        AS Repeat_Customer_Revenue,

    ROUND(SUM(CASE WHEN Total_Orders = 1
        THEN Total_Revenue ELSE 0 END), 2)
        AS One_Time_Customer_Revenue,

    ROUND(
        SUM(CASE WHEN Total_Orders >= 2
            THEN Total_Revenue ELSE 0 END)
        * 100.0 / NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Repeat_Revenue_Percentage

FROM RFM_Segmentation

GROUP BY RFM_Segment

ORDER BY Repeat_Purchase_Rate DESC,
         Repeat_Customer_Revenue DESC;
         
-- Step 7.8.9.3: Analyse RFM Segment Scoring Profiles

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Combined_RFM AS
(
    SELECT
        *,
        R_Score + F_Score + M_Score
            AS Combined_RFM_Score,

        CONCAT(R_Score, F_Score, M_Score)
            AS RFM_Code

    FROM RFM_Scores
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM Combined_RFM
)

SELECT
    RFM_Segment,

    COUNT(*) AS Total_Customers,

    ROUND(AVG(R_Score), 2)
        AS Average_R_Score,

    ROUND(AVG(F_Score), 2)
        AS Average_F_Score,

    ROUND(AVG(M_Score), 2)
        AS Average_M_Score,

    ROUND(AVG(Combined_RFM_Score), 2)
        AS Average_Combined_RFM_Score,

    MIN(Combined_RFM_Score)
        AS Minimum_Combined_Score,

    MAX(Combined_RFM_Score)
        AS Maximum_Combined_Score,

    COUNT(DISTINCT RFM_Code)
        AS Distinct_RFM_Codes,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    ROUND(AVG(Total_Orders), 2)
        AS Average_Orders,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue

FROM RFM_Segmentation

GROUP BY RFM_Segment

ORDER BY Average_Combined_RFM_Score DESC;

-- Step 7.8.9.4: Analyse Strategic Customer Priorities and Revenue Concentration

WITH RFM_Scores AS
(
    SELECT
        CustomerID,
        Recency_Days,
        Total_Orders,
        Total_Revenue,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM RFM_Scores
),

Strategic_Priorities AS
(
    SELECT
        *,

        CASE
            WHEN RFM_Segment IN
                ('Champions', 'Loyal Customers')
                THEN 'Retain & Reward'

            WHEN RFM_Segment IN
                ('Potential Loyalists',
                 'New Customers',
                 'Promising Customers')
                THEN 'Develop & Grow'

            WHEN RFM_Segment IN
                ('Cannot Lose Them', 'At Risk')
                THEN 'Reactivate & Recover'

            WHEN RFM_Segment = 'Need Attention'
                THEN 'Engage & Nurture'

            WHEN RFM_Segment IN
                ('Hibernating', 'Lost Customers')
                THEN 'Low-Cost Re-engagement'

            ELSE 'Unknown'

        END AS Strategic_Action

    FROM RFM_Segmentation
)

SELECT
    Strategic_Action,

    COUNT(DISTINCT RFM_Segment)
        AS Total_RFM_Segments,

    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER (), 2
    ) AS Revenue_Contribution_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Revenue_Per_Customer,

    ROUND(AVG(Total_Orders), 2)
        AS Average_Orders_Per_Customer,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Recency,

    SUM(CASE WHEN Total_Orders >= 2
        THEN 1 ELSE 0 END)
        AS Repeat_Customers,

    ROUND(
        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS Repeat_Purchase_Rate,

    ROUND(
        (SUM(Total_Revenue) /
         SUM(SUM(Total_Revenue)) OVER ())
        /
        (COUNT(*) /
         SUM(COUNT(*)) OVER ()),
        2
    ) AS Revenue_Concentration_Index

FROM Strategic_Priorities

GROUP BY Strategic_Action

ORDER BY Total_Revenue DESC;

-- Step 7.8.11.1: Create Reusable RFM Customer View

CREATE OR REPLACE VIEW vw_customer_rfm AS

WITH RFM_Scores AS
(
    SELECT
        *,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
            WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
            WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
            WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
            WHEN Recency_Days >= 181 THEN 1
            ELSE NULL
        END AS R_Score,

        CASE
            WHEN Total_Orders >= 7 THEN 5
            WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
            WHEN Total_Orders = 3 THEN 3
            WHEN Total_Orders = 2 THEN 2
            WHEN Total_Orders = 1 THEN 1
            ELSE NULL
        END AS F_Score,

        CASE
            WHEN Total_Revenue > 2055.51 THEN 5
            WHEN Total_Revenue > 933.26 THEN 4
            WHEN Total_Revenue > 487.51 THEN 3
            WHEN Total_Revenue > 249.00 THEN 2
            WHEN Total_Revenue > 0 THEN 1
            ELSE NULL
        END AS M_Score

    FROM vw_customer_recency
),

Combined_RFM AS
(
    SELECT
        *,

        R_Score + F_Score + M_Score
            AS Combined_RFM_Score,

        CONCAT(R_Score, F_Score, M_Score)
            AS RFM_Code

    FROM RFM_Scores
),

RFM_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS RFM_Segment

    FROM Combined_RFM
),

Strategic_Priorities AS
(
    SELECT
        *,

        CASE
            WHEN RFM_Segment IN
                ('Champions', 'Loyal Customers')
                THEN 'Retain & Reward'

            WHEN RFM_Segment IN
                ('Potential Loyalists',
                 'New Customers',
                 'Promising Customers')
                THEN 'Develop & Grow'

            WHEN RFM_Segment IN
                ('Cannot Lose Them', 'At Risk')
                THEN 'Reactivate & Recover'

            WHEN RFM_Segment = 'Need Attention'
                THEN 'Engage & Nurture'

            WHEN RFM_Segment IN
                ('Hibernating', 'Lost Customers')
                THEN 'Low-Cost Re-engagement'

            ELSE 'Unknown'

        END AS Strategic_Action

    FROM RFM_Segmentation
)

SELECT
    *,

    CASE RFM_Segment
        WHEN 'Champions' THEN 1
        WHEN 'Loyal Customers' THEN 2
        WHEN 'Potential Loyalists' THEN 3
        WHEN 'New Customers' THEN 4
        WHEN 'Promising Customers' THEN 5
        WHEN 'Need Attention' THEN 6
        WHEN 'Cannot Lose Them' THEN 7
        WHEN 'At Risk' THEN 8
        WHEN 'Hibernating' THEN 9
        WHEN 'Lost Customers' THEN 10
        ELSE 11
    END AS RFM_Sort_Order

FROM Strategic_Priorities;

-- Step 7.8.11.2A: Verify RFM Customer View Structure

SELECT
    ORDINAL_POSITION AS Column_Number,
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_customer_retention'
    AND TABLE_NAME = 'vw_customer_rfm'
ORDER BY ORDINAL_POSITION;

-- Step 7.8.11.2B: Verify RFM Customer View Records

SELECT
    COUNT(*) AS Total_Records,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(DISTINCT RFM_Code)
        AS Distinct_RFM_Codes,

    COUNT(DISTINCT RFM_Segment)
        AS Total_RFM_Segments,

    COUNT(DISTINCT Strategic_Action)
        AS Total_Strategic_Actions,

    MIN(RFM_Sort_Order)
        AS Minimum_Sort_Order,

    MAX(RFM_Sort_Order)
        AS Maximum_Sort_Order,

    SUM(Total_Orders)
        AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue

FROM vw_customer_rfm;

-- Step 7.8.11.2C: Preview RFM Customer View Records

SELECT
    CustomerID,
    R_Score,
    F_Score,
    M_Score,
    Combined_RFM_Score,
    RFM_Code,
    RFM_Segment,
    Strategic_Action,
    RFM_Sort_Order
FROM vw_customer_rfm
ORDER BY CustomerID
LIMIT 10;

-- Step 7.8.12.1: Validate RFM Score Integrity and Calculation Accuracy

SELECT
    COUNT(*) AS Total_Customers,

    SUM(
        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
            THEN 1 ELSE 0
        END
    ) AS Missing_RFM_Scores,

    SUM(
        CASE
            WHEN R_Score NOT BETWEEN 1 AND 5
                OR F_Score NOT BETWEEN 1 AND 5
                OR M_Score NOT BETWEEN 1 AND 5
            THEN 1 ELSE 0
        END
    ) AS Invalid_Individual_Scores,

    SUM(
        CASE
            WHEN NOT (R_Score <=> 
                CASE
                    WHEN Recency_Days BETWEEN 1 AND 13 THEN 5
                    WHEN Recency_Days BETWEEN 14 AND 33 THEN 4
                    WHEN Recency_Days BETWEEN 34 AND 72 THEN 3
                    WHEN Recency_Days BETWEEN 73 AND 180 THEN 2
                    WHEN Recency_Days >= 181 THEN 1
                    ELSE NULL
                END)
            THEN 1 ELSE 0
        END
    ) AS Incorrect_R_Scores,

    SUM(
        CASE
            WHEN NOT (F_Score <=>
                CASE
                    WHEN Total_Orders >= 7 THEN 5
                    WHEN Total_Orders BETWEEN 4 AND 6 THEN 4
                    WHEN Total_Orders = 3 THEN 3
                    WHEN Total_Orders = 2 THEN 2
                    WHEN Total_Orders = 1 THEN 1
                    ELSE NULL
                END)
            THEN 1 ELSE 0
        END
    ) AS Incorrect_F_Scores,

    SUM(
        CASE
            WHEN NOT (M_Score <=>
                CASE
                    WHEN Total_Revenue > 2055.51 THEN 5
                    WHEN Total_Revenue > 933.26 THEN 4
                    WHEN Total_Revenue > 487.51 THEN 3
                    WHEN Total_Revenue > 249.00 THEN 2
                    WHEN Total_Revenue > 0 THEN 1
                    ELSE NULL
                END)
            THEN 1 ELSE 0
        END
    ) AS Incorrect_M_Scores,

    SUM(
        CASE
            WHEN Combined_RFM_Score IS NULL
                OR Combined_RFM_Score NOT BETWEEN 3 AND 15
            THEN 1 ELSE 0
        END
    ) AS Invalid_Combined_Scores,

    SUM(
        CASE
            WHEN NOT (
                Combined_RFM_Score <=>
                (R_Score + F_Score + M_Score)
            )
            THEN 1 ELSE 0
        END
    ) AS Incorrect_Combined_Scores,

    SUM(
        CASE
            WHEN RFM_Code IS NULL
                OR RFM_Code NOT REGEXP '^[1-5]{3}$'
            THEN 1 ELSE 0
        END
    ) AS Invalid_RFM_Codes,

    SUM(
        CASE
            WHEN NOT (
                RFM_Code <=>
                CONCAT(R_Score, F_Score, M_Score)
            )
            THEN 1 ELSE 0
        END
    ) AS Incorrect_RFM_Codes,

    MIN(Combined_RFM_Score)
        AS Minimum_RFM_Score,

    MAX(Combined_RFM_Score)
        AS Maximum_RFM_Score,

    ROUND(AVG(Combined_RFM_Score), 2)
        AS Average_RFM_Score,

    COUNT(DISTINCT RFM_Code)
        AS Distinct_RFM_Codes

FROM vw_customer_rfm;

-- Step 7.8.12.2: Validate RFM Segmentation and Strategic Action Accuracy

WITH Expected_Segmentation AS
(
    SELECT
        *,

        CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                THEN 'Unknown'

            WHEN R_Score >= 4
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Champions'

            WHEN R_Score <= 2
                AND F_Score >= 4
                AND M_Score >= 4
                THEN 'Cannot Lose Them'

            WHEN R_Score >= 3
                AND F_Score >= 4
                THEN 'Loyal Customers'

            WHEN R_Score = 5
                AND F_Score = 1
                THEN 'New Customers'

            WHEN R_Score >= 4
                AND F_Score >= 2
                THEN 'Potential Loyalists'

            WHEN R_Score = 4
                AND F_Score = 1
                THEN 'Promising Customers'

            WHEN R_Score <= 2
                AND (F_Score >= 3 OR M_Score >= 4)
                THEN 'At Risk'

            WHEN R_Score = 1
                AND F_Score <= 2
                AND M_Score <= 2
                THEN 'Lost Customers'

            WHEN R_Score <= 2
                THEN 'Hibernating'

            ELSE 'Need Attention'

        END AS Expected_RFM_Segment

    FROM vw_customer_rfm
),

Expected_Actions AS
(
    SELECT
        *,

        CASE
            WHEN Expected_RFM_Segment IN
                ('Champions', 'Loyal Customers')
                THEN 'Retain & Reward'

            WHEN Expected_RFM_Segment IN
                ('Potential Loyalists',
                 'New Customers',
                 'Promising Customers')
                THEN 'Develop & Grow'

            WHEN Expected_RFM_Segment IN
                ('Cannot Lose Them', 'At Risk')
                THEN 'Reactivate & Recover'

            WHEN Expected_RFM_Segment = 'Need Attention'
                THEN 'Engage & Nurture'

            WHEN Expected_RFM_Segment IN
                ('Hibernating', 'Lost Customers')
                THEN 'Low-Cost Re-engagement'

            ELSE 'Unknown'

        END AS Expected_Strategic_Action,

        CASE Expected_RFM_Segment
            WHEN 'Champions' THEN 1
            WHEN 'Loyal Customers' THEN 2
            WHEN 'Potential Loyalists' THEN 3
            WHEN 'New Customers' THEN 4
            WHEN 'Promising Customers' THEN 5
            WHEN 'Need Attention' THEN 6
            WHEN 'Cannot Lose Them' THEN 7
            WHEN 'At Risk' THEN 8
            WHEN 'Hibernating' THEN 9
            WHEN 'Lost Customers' THEN 10
            ELSE 11
        END AS Expected_Sort_Order

    FROM Expected_Segmentation
)

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID)
        AS Unique_Customers,

    COUNT(DISTINCT RFM_Segment)
        AS Total_RFM_Segments,

    COUNT(DISTINCT Strategic_Action)
        AS Total_Strategic_Actions,

    SUM(CASE
        WHEN RFM_Segment IS NULL
            OR RFM_Segment = 'Unknown'
        THEN 1 ELSE 0
    END) AS Missing_Or_Unknown_Segments,

    SUM(CASE
        WHEN NOT (RFM_Segment <=> Expected_RFM_Segment)
        THEN 1 ELSE 0
    END) AS Incorrect_RFM_Segments,

    SUM(CASE
        WHEN Strategic_Action IS NULL
            OR Strategic_Action = 'Unknown'
        THEN 1 ELSE 0
    END) AS Missing_Or_Unknown_Actions,

    SUM(CASE
        WHEN NOT (Strategic_Action <=> Expected_Strategic_Action)
        THEN 1 ELSE 0
    END) AS Incorrect_Strategic_Actions,

    SUM(CASE
        WHEN RFM_Sort_Order IS NULL
            OR RFM_Sort_Order NOT BETWEEN 1 AND 10
        THEN 1 ELSE 0
    END) AS Invalid_Sort_Orders,

    SUM(CASE
        WHEN NOT (RFM_Sort_Order <=> Expected_Sort_Order)
        THEN 1 ELSE 0
    END) AS Incorrect_Sort_Orders,

    MIN(RFM_Sort_Order)
        AS Minimum_Sort_Order,

    MAX(RFM_Sort_Order)
        AS Maximum_Sort_Order,

    CASE
        WHEN COUNT(*) = 4338
            AND COUNT(DISTINCT CustomerID) = 4338
            AND COUNT(DISTINCT RFM_Segment) = 10
            AND COUNT(DISTINCT Strategic_Action) = 5

            AND SUM(CASE
                WHEN RFM_Segment IS NULL
                    OR RFM_Segment = 'Unknown'
                    OR Strategic_Action IS NULL
                    OR Strategic_Action = 'Unknown'
                    OR RFM_Sort_Order IS NULL
                    OR RFM_Sort_Order NOT BETWEEN 1 AND 10
                    OR NOT (RFM_Segment <=> Expected_RFM_Segment)
                    OR NOT (Strategic_Action <=> Expected_Strategic_Action)
                    OR NOT (RFM_Sort_Order <=> Expected_Sort_Order)
                THEN 1 ELSE 0
            END) = 0

        THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Expected_Actions;

-- Step 7.8.12.3: Reconcile Customer, Order, Quantity and Revenue Metrics

WITH Source_Customer_Summary AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders,
        SUM(Quantity) AS Total_Units,
        ROUND(SUM(Transaction_Amount), 2) AS Total_Revenue
    FROM vw_customer_transactions
    GROUP BY CustomerID
),

Source_Metrics AS
(
    SELECT
        COUNT(*) AS Total_Customers,
        SUM(Total_Orders) AS Total_Orders,
        SUM(Total_Units) AS Total_Units,
        ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END) AS Repeat_Customers,

        SUM(CASE WHEN Total_Orders = 1
            THEN 1 ELSE 0 END) AS One_Time_Customers

    FROM Source_Customer_Summary
),

RFM_Metrics AS
(
    SELECT
        COUNT(*) AS Total_Customers,
        SUM(Total_Orders) AS Total_Orders,
        SUM(Total_Units_Purchased) AS Total_Units,
        ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

        SUM(CASE WHEN Total_Orders >= 2
            THEN 1 ELSE 0 END) AS Repeat_Customers,

        SUM(CASE WHEN Total_Orders = 1
            THEN 1 ELSE 0 END) AS One_Time_Customers

    FROM vw_customer_rfm
),

Reconciliation AS
(
    SELECT
        1 AS Metric_Order,
        'Total Customers' AS Metric,
        S.Total_Customers AS Source_Value,
        R.Total_Customers AS RFM_Value
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R

    UNION ALL

    SELECT
        2,
        'Total Orders',
        S.Total_Orders,
        R.Total_Orders
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R

    UNION ALL

    SELECT
        3,
        'Total Units Purchased',
        S.Total_Units,
        R.Total_Units
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R

    UNION ALL

    SELECT
        4,
        'Total Revenue',
        S.Total_Revenue,
        R.Total_Revenue
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R

    UNION ALL

    SELECT
        5,
        'Repeat Customers',
        S.Repeat_Customers,
        R.Repeat_Customers
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R

    UNION ALL

    SELECT
        6,
        'One-Time Customers',
        S.One_Time_Customers,
        R.One_Time_Customers
    FROM Source_Metrics S
    CROSS JOIN RFM_Metrics R
)

SELECT
    Metric,
    ROUND(Source_Value, 2) AS Source_Value,
    ROUND(RFM_Value, 2) AS RFM_Value,

    ROUND(RFM_Value - Source_Value, 2)
        AS Difference,

    CASE
        WHEN Source_Value = RFM_Value THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Reconciliation
ORDER BY Metric_Order;

-- Step 7.8.12.4: Generate Final RFM Validation Summary

WITH Source_Customers AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders,
        SUM(Quantity) AS Total_Units,
        ROUND(SUM(Transaction_Amount), 2) AS Total_Revenue,
        MIN(Order_Date) AS First_Purchase_Date,
        MAX(Order_Date) AS Last_Purchase_Date
    FROM vw_customer_transactions
    GROUP BY CustomerID
),

Customer_Reconciliation AS
(
    SELECT
        COUNT(*) AS Mismatched_Customers
    FROM Source_Customers S
    LEFT JOIN vw_customer_rfm R
        ON S.CustomerID = R.CustomerID
    WHERE R.CustomerID IS NULL
        OR NOT (S.Total_Orders <=> R.Total_Orders)
        OR NOT (S.Total_Units <=> R.Total_Units_Purchased)
        OR NOT (S.Total_Revenue <=> R.Total_Revenue)
        OR NOT (S.First_Purchase_Date <=> R.First_Purchase_Date)
        OR NOT (S.Last_Purchase_Date <=> R.Last_Purchase_Date)
),

Validation_Metrics AS
(
    SELECT
        COUNT(*) AS Total_Customers,

        COUNT(*) - COUNT(DISTINCT CustomerID)
            AS Duplicate_Or_Missing_Customers,

        COUNT(DISTINCT RFM_Segment)
            AS Total_Segments,

        COUNT(DISTINCT Strategic_Action)
            AS Total_Actions,

        COUNT(DISTINCT RFM_Code)
            AS Total_RFM_Codes,

        SUM(Total_Orders) AS Total_Orders,

        SUM(Total_Units_Purchased) AS Total_Units,

        ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

        SUM(CASE
            WHEN R_Score IS NULL
                OR F_Score IS NULL
                OR M_Score IS NULL
                OR R_Score NOT BETWEEN 1 AND 5
                OR F_Score NOT BETWEEN 1 AND 5
                OR M_Score NOT BETWEEN 1 AND 5
            THEN 1 ELSE 0
        END) AS Invalid_Scores,

        SUM(CASE
            WHEN Combined_RFM_Score IS NULL
                OR Combined_RFM_Score NOT BETWEEN 3 AND 15
                OR NOT (
                    Combined_RFM_Score <=>
                    (R_Score + F_Score + M_Score)
                )
            THEN 1 ELSE 0
        END) AS Invalid_Combined_Scores,

        SUM(CASE
            WHEN RFM_Code IS NULL
                OR RFM_Code NOT REGEXP '^[1-5]{3}$'
                OR NOT (
                    RFM_Code <=>
                    CONCAT(R_Score, F_Score, M_Score)
                )
            THEN 1 ELSE 0
        END) AS Invalid_RFM_Codes,

        SUM(CASE
            WHEN RFM_Segment IS NULL
                OR RFM_Segment = 'Unknown'
                OR Strategic_Action IS NULL
                OR Strategic_Action = 'Unknown'
            THEN 1 ELSE 0
        END) AS Unclassified_Customers,

        SUM(CASE
            WHEN RFM_Sort_Order IS NULL
                OR RFM_Sort_Order NOT BETWEEN 1 AND 10
            THEN 1 ELSE 0
        END) AS Invalid_Sort_Orders

    FROM vw_customer_rfm
)

SELECT
    V.*,
    C.Mismatched_Customers,

    CASE
        WHEN V.Total_Customers = 4338
            AND V.Duplicate_Or_Missing_Customers = 0
            AND V.Total_Segments = 10
            AND V.Total_Actions = 5
            AND V.Total_RFM_Codes = 112
            AND V.Total_Orders = 18532
            AND V.Total_Units = 5152002
            AND V.Total_Revenue = 8887208.89
            AND V.Invalid_Scores = 0
            AND V.Invalid_Combined_Scores = 0
            AND V.Invalid_RFM_Codes = 0
            AND V.Unclassified_Customers = 0
            AND V.Invalid_Sort_Orders = 0
            AND C.Mismatched_Customers = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS Final_Validation_Status

FROM Validation_Metrics V
CROSS JOIN Customer_Reconciliation C;

-- Step 7.9.1: Establish Customer Inactivity Baseline

SELECT
    COUNT(*) AS Total_Customers,
    MIN(Analysis_Reference_Date) AS Reference_Date,
    MIN(Recency_Days) AS Minimum_Inactivity_Days,
    MAX(Recency_Days) AS Maximum_Inactivity_Days,
    ROUND(AVG(Recency_Days), 2) AS Average_Inactivity_Days,

    SUM(CASE WHEN Recency_Days <= 90
        THEN 1 ELSE 0 END) AS Active_Customers,

    SUM(CASE WHEN Recency_Days > 90
        THEN 1 ELSE 0 END) AS Inactive_Customers,

    ROUND(
        100.0 * SUM(CASE WHEN Recency_Days > 90
            THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS Inactive_Customer_Percentage

FROM vw_customer_rfm;

-- Step 7.9.2: Analyse Customer Inactivity Distribution

SELECT
    Recency_Segment,
    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2
    ) AS Customer_Percentage,

    MIN(Recency_Days) AS Minimum_Inactivity_Days,
    MAX(Recency_Days) AS Maximum_Inactivity_Days,
    ROUND(AVG(Recency_Days), 2) AS Average_Inactivity_Days,

    SUM(Total_Orders) AS Total_Orders,
    ROUND(SUM(Total_Revenue), 2) AS Historical_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER(), 2
    ) AS Revenue_Percentage

FROM vw_customer_rfm
GROUP BY Recency_Segment, Recency_Sort_Order
ORDER BY Recency_Sort_Order;

-- Step 7.9.3: Analyse Repeat and One-Time Customer Inactivity

SELECT
    Customer_Type,
    COUNT(*) AS Total_Customers,

    SUM(CASE WHEN Recency_Days <= 90
        THEN 1 ELSE 0 END) AS Active_Customers,

    SUM(CASE WHEN Recency_Days > 90
        THEN 1 ELSE 0 END) AS Inactive_Customers,

    ROUND(
        100.0 * SUM(CASE WHEN Recency_Days > 90
            THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS Inactivity_Rate,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Inactivity_Days,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(SUM(CASE WHEN Recency_Days > 90
        THEN Total_Revenue ELSE 0 END), 2
    ) AS Inactive_Customer_Revenue,

    ROUND(
        100.0 * SUM(CASE WHEN Recency_Days > 90
            THEN Total_Revenue ELSE 0 END) /
        NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Inactive_Revenue_Percentage

FROM vw_customer_rfm
GROUP BY Customer_Type
ORDER BY Total_Customers DESC;

-- Step 7.9.4: Identify High-Value Inactive Customers

SELECT
    Customer_Value_Segment,
    COUNT(*) AS Total_Customers,

    SUM(CASE WHEN Recency_Days > 90
        THEN 1 ELSE 0 END) AS Inactive_Customers,

    ROUND(
        100.0 * SUM(CASE WHEN Recency_Days > 90
            THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS Inactivity_Rate,

    ROUND(AVG(CASE WHEN Recency_Days > 90
        THEN Recency_Days END), 2
    ) AS Average_Inactivity_Days,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Revenue,

    ROUND(SUM(CASE WHEN Recency_Days > 90
        THEN Total_Revenue ELSE 0 END), 2
    ) AS Inactive_Customer_Revenue,

    ROUND(
        100.0 * SUM(CASE WHEN Recency_Days > 90
            THEN Total_Revenue ELSE 0 END) /
        NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Inactive_Revenue_Percentage

FROM vw_customer_rfm
GROUP BY Customer_Value_Segment, Value_Sort_Order
ORDER BY Value_Sort_Order;

-- Step 7.9.5: Analyse Historical Revenue Associated with Inactive Customers

SELECT
    RFM_Segment,
    COUNT(*) AS Inactive_Customers,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2
    ) AS Inactive_Customer_Percentage,

    SUM(Total_Orders) AS Historical_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Historical_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER(), 2
    ) AS Historical_Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Customer_Revenue,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Inactivity_Days

FROM vw_customer_rfm
WHERE Recency_Days > 90
GROUP BY RFM_Segment
ORDER BY Historical_Revenue DESC;

-- Step 7.9.6: Develop Customer Risk Classification
-- Proposed rule-based categories, not predicted churn probabilities

WITH Customer_Risk AS
(
    SELECT
        *,
        CASE
            WHEN Recency_Days BETWEEN 1 AND 30
                THEN 'Low Risk'
            WHEN Recency_Days BETWEEN 31 AND 60
                THEN 'Moderate Risk'
            WHEN Recency_Days BETWEEN 61 AND 90
                THEN 'Elevated Risk'
            WHEN Recency_Days BETWEEN 91 AND 180
                THEN 'High Risk'
            WHEN Recency_Days BETWEEN 181 AND 270
                THEN 'Very High Risk'
            WHEN Recency_Days > 270
                THEN 'Critical Risk'
            ELSE 'Unknown'
        END AS Customer_Risk_Category
    FROM vw_customer_rfm
)

SELECT
    Customer_Risk_Category,
    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2
    ) AS Customer_Percentage,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Inactivity_Days,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN Customer_Type = 'One-Time'
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    SUM(CASE WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
        THEN 1 ELSE 0 END) AS High_Value_Customers,

    SUM(Total_Orders) AS Historical_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Historical_Revenue,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Customer_Revenue

FROM Customer_Risk
GROUP BY Customer_Risk_Category
ORDER BY MIN(Recency_Days);

-- Step 7.9.7: Identify Priority Reactivation Customers
-- Proposed priority rules based on inactivity, value and purchase history

WITH Reactivation_Priority AS
(
    SELECT
        *,
        CASE
            WHEN Recency_Days <= 90
                THEN 'No Immediate Reactivation'

            WHEN Recency_Days > 90
                AND Customer_Value_Segment IN ('Platinum', 'Gold')
                THEN 'Priority 1 - Very High'

            WHEN Recency_Days > 90
                AND Customer_Type = 'Repeat'
                THEN 'Priority 2 - High'

            WHEN Recency_Days > 90
                AND Customer_Value_Segment = 'Silver'
                THEN 'Priority 3 - Medium'

            WHEN Recency_Days > 90
                THEN 'Priority 4 - Low'

            ELSE 'Unknown'
        END AS Reactivation_Priority

    FROM vw_customer_rfm
)

SELECT
    Reactivation_Priority,
    COUNT(*) AS Total_Customers,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2
    ) AS Customer_Percentage,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN Customer_Type = 'One-Time'
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    SUM(Total_Orders) AS Historical_Orders,

    ROUND(SUM(Total_Revenue), 2)
        AS Historical_Revenue,

    ROUND(
        SUM(Total_Revenue) * 100.0 /
        SUM(SUM(Total_Revenue)) OVER(), 2
    ) AS Revenue_Percentage,

    ROUND(AVG(Total_Revenue), 2)
        AS Average_Customer_Revenue,

    ROUND(AVG(Recency_Days), 2)
        AS Average_Inactivity_Days

FROM Reactivation_Priority
GROUP BY Reactivation_Priority
ORDER BY Reactivation_Priority;

-- Step 7.9.8: Generate Customer Reactivation Business Insights

SELECT
    COUNT(*) AS Total_Inactive_Customers,

    ROUND(SUM(Total_Revenue), 2)
        AS Total_Inactive_Customer_Revenue,

    SUM(CASE
        WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
        THEN 1 ELSE 0
    END) AS High_Value_Inactive_Customers,

    ROUND(SUM(CASE
        WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
        THEN Total_Revenue ELSE 0
    END), 2) AS High_Value_Inactive_Revenue,

    SUM(CASE
        WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0
    END) AS Inactive_Repeat_Customers,

    SUM(CASE
        WHEN Customer_Type = 'One-Time'
        THEN 1 ELSE 0
    END) AS Inactive_One_Time_Customers,

    SUM(CASE
        WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
            OR Customer_Type = 'Repeat'
        THEN 1 ELSE 0
    END) AS Priority_Reactivation_Customers,

    ROUND(SUM(CASE
        WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
            OR Customer_Type = 'Repeat'
        THEN Total_Revenue ELSE 0
    END), 2) AS Priority_Historical_Revenue,

    ROUND(
        100.0 * SUM(CASE
            WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
                OR Customer_Type = 'Repeat'
            THEN Total_Revenue ELSE 0
        END) / NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Priority_Revenue_Percentage

FROM vw_customer_rfm
WHERE Recency_Days > 90;

-- Step 7.9.9: Create Reusable Customer Inactivity and Risk View

CREATE OR REPLACE VIEW vw_customer_risk AS

WITH Risk_Classification AS
(
    SELECT
        *,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 30 THEN 'Low Risk'
            WHEN Recency_Days BETWEEN 31 AND 60 THEN 'Moderate Risk'
            WHEN Recency_Days BETWEEN 61 AND 90 THEN 'Elevated Risk'
            WHEN Recency_Days BETWEEN 91 AND 180 THEN 'High Risk'
            WHEN Recency_Days BETWEEN 181 AND 270 THEN 'Very High Risk'
            WHEN Recency_Days > 270 THEN 'Critical Risk'
            ELSE 'Unknown'
        END AS Customer_Risk_Category,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 90 THEN 'Active'
            WHEN Recency_Days > 90 THEN 'Inactive'
            ELSE 'Unknown'
        END AS Customer_Activity_Status,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 90 THEN 0
            WHEN Recency_Days > 90 THEN 1
            ELSE NULL
        END AS Inactive_Flag,

        CASE
            WHEN Customer_Value_Segment IN ('Platinum', 'Gold')
                THEN 1
            ELSE 0
        END AS High_Value_Flag,

        CASE
            WHEN Recency_Days BETWEEN 1 AND 90
                THEN 'No Immediate Reactivation'

            WHEN Recency_Days > 90
                AND Customer_Value_Segment IN ('Platinum', 'Gold')
                THEN 'Priority 1 - Very High'

            WHEN Recency_Days > 90
                AND Customer_Type = 'Repeat'
                THEN 'Priority 2 - High'

            WHEN Recency_Days > 90
                AND Customer_Value_Segment = 'Silver'
                THEN 'Priority 3 - Medium'

            WHEN Recency_Days > 90
                THEN 'Priority 4 - Low'

            ELSE 'Unknown'
        END AS Reactivation_Priority

    FROM vw_customer_rfm
)

SELECT
    *,

    CASE Customer_Risk_Category
        WHEN 'Low Risk' THEN 1
        WHEN 'Moderate Risk' THEN 2
        WHEN 'Elevated Risk' THEN 3
        WHEN 'High Risk' THEN 4
        WHEN 'Very High Risk' THEN 5
        WHEN 'Critical Risk' THEN 6
        ELSE 7
    END AS Risk_Sort_Order,

    CASE Reactivation_Priority
        WHEN 'Priority 1 - Very High' THEN 1
        WHEN 'Priority 2 - High' THEN 2
        WHEN 'Priority 3 - Medium' THEN 3
        WHEN 'Priority 4 - Low' THEN 4
        WHEN 'No Immediate Reactivation' THEN 5
        ELSE 6
    END AS Reactivation_Sort_Order,

    CASE
        WHEN Reactivation_Priority IN
            ('Priority 1 - Very High', 'Priority 2 - High')
            THEN 1
        ELSE 0
    END AS Priority_Reactivation_Flag,

    CASE
        WHEN Inactive_Flag = 1 THEN Total_Revenue
        WHEN Inactive_Flag = 0 THEN 0
        ELSE NULL
    END AS Inactive_Historical_Revenue

FROM Risk_Classification;

-- Step 7.9.10: Validate Customer Inactivity and Risk View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    COUNT(DISTINCT Customer_Risk_Category)
        AS Total_Risk_Categories,

    COUNT(DISTINCT Reactivation_Priority)
        AS Total_Priority_Categories,

    SUM(CASE WHEN Customer_Activity_Status = 'Active'
        THEN 1 ELSE 0 END) AS Active_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    SUM(High_Value_Flag) AS High_Value_Customers,

    SUM(CASE WHEN Inactive_Flag = 1
        AND High_Value_Flag = 1
        THEN 1 ELSE 0 END) AS High_Value_Inactive_Customers,

    SUM(Priority_Reactivation_Flag)
        AS Priority_Reactivation_Customers,

    ROUND(SUM(Inactive_Historical_Revenue), 2)
        AS Inactive_Historical_Revenue,

    ROUND(SUM(CASE WHEN Priority_Reactivation_Flag = 1
        THEN Total_Revenue ELSE 0 END), 2)
        AS Priority_Historical_Revenue,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    SUM(CASE
        WHEN Customer_Risk_Category IS NULL
            OR Customer_Risk_Category = 'Unknown'
            OR Customer_Activity_Status IS NULL
            OR Customer_Activity_Status = 'Unknown'
            OR Reactivation_Priority IS NULL
            OR Reactivation_Priority = 'Unknown'
            OR Inactive_Flag IS NULL
            OR Risk_Sort_Order IS NULL
            OR Risk_Sort_Order NOT BETWEEN 1 AND 6
            OR Reactivation_Sort_Order IS NULL
            OR Reactivation_Sort_Order NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0
    END) AS Invalid_Classifications

FROM vw_customer_risk;

-- Step 7.10.1: Validate Customer Cohort Analysis Baseline

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    MIN(First_Purchase_Date) AS Earliest_First_Purchase,

    MAX(First_Purchase_Date) AS Latest_First_Purchase,

    COUNT(DISTINCT DATE_FORMAT(First_Purchase_Date, '%Y-%m'))
        AS Total_Cohort_Months,

    MIN(Last_Purchase_Date) AS Earliest_Last_Purchase,

    MAX(Last_Purchase_Date) AS Latest_Last_Purchase,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    SUM(CASE
        WHEN First_Purchase_Date IS NULL
            OR Last_Purchase_Date IS NULL
            OR First_Purchase_Date > Last_Purchase_Date
        THEN 1 ELSE 0
    END) AS Invalid_Purchase_Dates

FROM vw_customer_risk;

-- Step 7.10.2: Analyse Monthly Customer Cohort Sizes
-- Cohorts represent first observed purchases, not confirmed acquisition dates
-- December 2011 contains partial-month data through December 9

SELECT
    DATE_FORMAT(First_Purchase_Date, '%Y-%m')
        AS Cohort_Month,

    COUNT(DISTINCT CustomerID)
        AS Cohort_Size,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0 /
        SUM(COUNT(DISTINCT CustomerID)) OVER(), 2
    ) AS Customer_Percentage,

    SUM(CASE WHEN Customer_Type = 'Repeat'
        THEN 1 ELSE 0 END) AS Repeat_Customers,

    SUM(CASE WHEN Customer_Type = 'One-Time'
        THEN 1 ELSE 0 END) AS One_Time_Customers,

    ROUND(
        100.0 * SUM(CASE WHEN Customer_Type = 'Repeat'
            THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS Observed_Repeat_Purchase_Rate,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(Total_Revenue), 2) AS Historical_Revenue,

    ROUND(AVG(Total_Revenue), 2) AS Average_Customer_Revenue

FROM vw_customer_risk
GROUP BY DATE_FORMAT(First_Purchase_Date, '%Y-%m')
ORDER BY Cohort_Month;

-- Step 7.10.3: Calculate Monthly Customer Cohort Activity
-- December 2011 is a partial observation month

WITH Customer_Cohorts AS
(
    SELECT
        CustomerID,
        CAST(DATE_FORMAT(First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month
    FROM vw_customer_risk
),

Monthly_Activity AS
(
    SELECT DISTINCT
        CustomerID,
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month
    FROM vw_customer_transactions
),

Cohort_Activity AS
(
    SELECT
        C.CustomerID,
        C.Cohort_Month,
        A.Activity_Month,

        TIMESTAMPDIFF(
            MONTH,
            C.Cohort_Month,
            A.Activity_Month
        ) AS Cohort_Index

    FROM Customer_Cohorts C
    INNER JOIN Monthly_Activity A
        ON C.CustomerID = A.CustomerID
)

SELECT
    DATE_FORMAT(Cohort_Month, '%Y-%m') AS Cohort_Month,
    DATE_FORMAT(Activity_Month, '%Y-%m') AS Activity_Month,
    Cohort_Index,
    COUNT(DISTINCT CustomerID) AS Active_Customers

FROM Cohort_Activity
GROUP BY Cohort_Month, Activity_Month, Cohort_Index
ORDER BY Cohort_Month, Cohort_Index;

-- Step 7.10.4: Calculate Monthly Customer Cohort Retention Rates
-- December 2011 retention is based on partial-month data

WITH Customer_Cohorts AS
(
    SELECT
        CustomerID,
        CAST(DATE_FORMAT(First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month
    FROM vw_customer_risk
),

Cohort_Sizes AS
(
    SELECT
        Cohort_Month,
        COUNT(DISTINCT CustomerID) AS Cohort_Size
    FROM Customer_Cohorts
    GROUP BY Cohort_Month
),

Monthly_Activity AS
(
    SELECT DISTINCT
        CustomerID,
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month
    FROM vw_customer_transactions
),

Cohort_Retention AS
(
    SELECT
        C.Cohort_Month,
        A.Activity_Month,

        TIMESTAMPDIFF(
            MONTH,
            C.Cohort_Month,
            A.Activity_Month
        ) AS Cohort_Index,

        COUNT(DISTINCT C.CustomerID) AS Active_Customers

    FROM Customer_Cohorts C
    INNER JOIN Monthly_Activity A
        ON C.CustomerID = A.CustomerID

    GROUP BY
        C.Cohort_Month,
        A.Activity_Month,
        Cohort_Index
)

SELECT
    DATE_FORMAT(R.Cohort_Month, '%Y-%m') AS Cohort_Month,

    DATE_FORMAT(R.Activity_Month, '%Y-%m') AS Activity_Month,

    R.Cohort_Index,
    S.Cohort_Size,
    R.Active_Customers,

    ROUND(
        R.Active_Customers * 100.0 /
        NULLIF(S.Cohort_Size, 0), 2
    ) AS Retention_Rate,

    CASE
        WHEN R.Activity_Month = '2011-12-01'
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status

FROM Cohort_Retention R
INNER JOIN Cohort_Sizes S
    ON R.Cohort_Month = S.Cohort_Month

ORDER BY R.Cohort_Month, R.Cohort_Index;

-- Step 7.10.5: Calculate Weighted Retention Rates by Cohort Index
-- Exclude partial December 2011 activity for fair comparison

WITH Customer_Cohorts AS
(
    SELECT
        CustomerID,
        CAST(DATE_FORMAT(First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month
    FROM vw_customer_risk
),

Cohort_Sizes AS
(
    SELECT
        Cohort_Month,
        COUNT(*) AS Cohort_Size
    FROM Customer_Cohorts
    GROUP BY Cohort_Month
),

Monthly_Activity AS
(
    SELECT DISTINCT
        CustomerID,
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month
    FROM vw_customer_transactions
    WHERE Order_Date < '2011-12-01'
),

Cohort_Retention AS
(
    SELECT
        C.Cohort_Month,

        TIMESTAMPDIFF(
            MONTH,
            C.Cohort_Month,
            A.Activity_Month
        ) AS Cohort_Index,

        COUNT(DISTINCT C.CustomerID) AS Active_Customers

    FROM Customer_Cohorts C
    INNER JOIN Monthly_Activity A
        ON C.CustomerID = A.CustomerID

    GROUP BY C.Cohort_Month, Cohort_Index
)

SELECT
    R.Cohort_Index,

    COUNT(DISTINCT R.Cohort_Month)
        AS Eligible_Cohorts,

    SUM(S.Cohort_Size)
        AS Eligible_Customers,

    SUM(R.Active_Customers)
        AS Active_Customers,

    ROUND(
        SUM(R.Active_Customers) * 100.0 /
        NULLIF(SUM(S.Cohort_Size), 0), 2
    ) AS Weighted_Retention_Rate,

    ROUND(
        AVG(R.Active_Customers * 100.0 /
        NULLIF(S.Cohort_Size, 0)), 2
    ) AS Average_Cohort_Retention_Rate

FROM Cohort_Retention R
INNER JOIN Cohort_Sizes S
    ON R.Cohort_Month = S.Cohort_Month

GROUP BY R.Cohort_Index
ORDER BY R.Cohort_Index;

-- Step 7.10.6: Analyse Monthly New and Returning Customer Activity
-- New customers represent first observed purchases
-- December 2011 is a partial observation month

WITH Monthly_Customers AS
(
    SELECT
        T.CustomerID,

        CAST(DATE_FORMAT(T.Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month,

        CAST(DATE_FORMAT(C.First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month,

        COUNT(DISTINCT T.InvoiceNo) AS Total_Orders,

        SUM(T.Transaction_Amount) AS Total_Revenue

    FROM vw_customer_transactions T
    INNER JOIN vw_customer_risk C
        ON T.CustomerID = C.CustomerID

    GROUP BY
        T.CustomerID,
        Activity_Month,
        Cohort_Month
)

SELECT
    DATE_FORMAT(Activity_Month, '%Y-%m') AS Activity_Month,

    COUNT(*) AS Total_Active_Customers,

    SUM(CASE WHEN Activity_Month = Cohort_Month
        THEN 1 ELSE 0 END) AS New_Customers,

    SUM(CASE WHEN Activity_Month > Cohort_Month
        THEN 1 ELSE 0 END) AS Returning_Customers,

    ROUND(
        100.0 * SUM(CASE WHEN Activity_Month > Cohort_Month
            THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS Returning_Customer_Percentage,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(SUM(CASE WHEN Activity_Month = Cohort_Month
        THEN Total_Revenue ELSE 0 END), 2)
        AS New_Customer_Revenue,

    ROUND(SUM(CASE WHEN Activity_Month > Cohort_Month
        THEN Total_Revenue ELSE 0 END), 2)
        AS Returning_Customer_Revenue,

    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue,

    ROUND(
        100.0 * SUM(CASE WHEN Activity_Month > Cohort_Month
            THEN Total_Revenue ELSE 0 END) /
        NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Returning_Revenue_Percentage,

    CASE
        WHEN Activity_Month = '2011-12-01'
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status

FROM Monthly_Customers
GROUP BY Activity_Month
ORDER BY Activity_Month;

-- Step 7.10.7: Analyse Monthly Cohort Revenue Performance
-- December 2011 represents partial-month activity

WITH Cohort_Revenue AS
(
    SELECT
        CAST(DATE_FORMAT(C.First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month,

        CAST(DATE_FORMAT(T.Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month,

        COUNT(DISTINCT T.CustomerID) AS Active_Customers,

        COUNT(DISTINCT T.InvoiceNo) AS Total_Orders,

        SUM(T.Quantity) AS Total_Units,

        SUM(T.Transaction_Amount) AS Total_Revenue

    FROM vw_customer_transactions T
    INNER JOIN vw_customer_risk C
        ON T.CustomerID = C.CustomerID

    GROUP BY Cohort_Month, Activity_Month
)

SELECT
    DATE_FORMAT(Cohort_Month, '%Y-%m') AS Cohort_Month,

    DATE_FORMAT(Activity_Month, '%Y-%m') AS Activity_Month,

    TIMESTAMPDIFF(MONTH, Cohort_Month, Activity_Month)
        AS Cohort_Index,

    Active_Customers,
    Total_Orders,
    Total_Units,

    ROUND(Total_Revenue, 2) AS Total_Revenue,

    ROUND(Total_Revenue / NULLIF(Active_Customers, 0), 2)
        AS Revenue_Per_Active_Customer,

    ROUND(Total_Revenue / NULLIF(Total_Orders, 0), 2)
        AS Average_Order_Value,

    CASE
        WHEN Activity_Month = '2011-12-01'
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status

FROM Cohort_Revenue
ORDER BY Cohort_Month, Cohort_Index;

-- Step 7.10.8: Analyse Cumulative Cohort Revenue and Customer Value
-- Historical customer value, not predicted lifetime value
-- December 2011 is a partial observation month

WITH Cohort_Sizes AS
(
    SELECT
        CAST(DATE_FORMAT(First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month,
        COUNT(*) AS Cohort_Size
    FROM vw_customer_risk
    GROUP BY Cohort_Month
),

Monthly_Revenue AS
(
    SELECT
        CAST(DATE_FORMAT(C.First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month,

        CAST(DATE_FORMAT(T.Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month,

        SUM(T.Transaction_Amount) AS Monthly_Revenue

    FROM vw_customer_transactions T
    INNER JOIN vw_customer_risk C
        ON T.CustomerID = C.CustomerID

    GROUP BY Cohort_Month, Activity_Month
),

Cumulative_Revenue AS
(
    SELECT
        M.Cohort_Month,
        M.Activity_Month,
        S.Cohort_Size,

        TIMESTAMPDIFF(
            MONTH, M.Cohort_Month, M.Activity_Month
        ) AS Cohort_Index,

        M.Monthly_Revenue,

        SUM(M.Monthly_Revenue) OVER(
            PARTITION BY M.Cohort_Month
            ORDER BY M.Activity_Month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Cumulative_Revenue

    FROM Monthly_Revenue M
    INNER JOIN Cohort_Sizes S
        ON M.Cohort_Month = S.Cohort_Month
)

SELECT
    DATE_FORMAT(Cohort_Month, '%Y-%m') AS Cohort_Month,
    DATE_FORMAT(Activity_Month, '%Y-%m') AS Activity_Month,
    Cohort_Index,
    Cohort_Size,

    ROUND(Monthly_Revenue, 2) AS Monthly_Revenue,

    ROUND(Cumulative_Revenue, 2) AS Cumulative_Revenue,

    ROUND(
        Cumulative_Revenue / NULLIF(Cohort_Size, 0), 2
    ) AS Cumulative_Revenue_Per_Customer,

    CASE
        WHEN Activity_Month = '2011-12-01'
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status

FROM Cumulative_Revenue
ORDER BY Cohort_Month, Cohort_Index;

-- Step 7.10.9: Create Tableau-Ready Cohort Retention View
-- Include zero-activity months but exclude unobserved future months
-- December 2011 is a partial observation month

CREATE OR REPLACE VIEW vw_cohort_retention AS

WITH Customer_Cohorts AS
(
    SELECT
        CustomerID,
        CAST(DATE_FORMAT(First_Purchase_Date, '%Y-%m-01')
            AS DATE) AS Cohort_Month
    FROM vw_customer_risk
),

Cohort_Sizes AS
(
    SELECT
        Cohort_Month,
        COUNT(*) AS Cohort_Size
    FROM Customer_Cohorts
    GROUP BY Cohort_Month
),

Observation_Months AS
(
    SELECT DISTINCT
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month
    FROM vw_sales_transactions
),

Monthly_Activity AS
(
    SELECT
        C.Cohort_Month,

        CAST(DATE_FORMAT(T.Order_Date, '%Y-%m-01')
            AS DATE) AS Activity_Month,

        COUNT(DISTINCT T.CustomerID) AS Active_Customers,
        COUNT(DISTINCT T.InvoiceNo) AS Total_Orders,
        SUM(T.Quantity) AS Total_Units,
        SUM(T.Transaction_Amount) AS Monthly_Revenue

    FROM vw_customer_transactions T
    INNER JOIN Customer_Cohorts C
        ON T.CustomerID = C.CustomerID

    GROUP BY C.Cohort_Month, Activity_Month
),

Cohort_Grid AS
(
    SELECT
        S.Cohort_Month,
        M.Activity_Month,

        TIMESTAMPDIFF(
            MONTH, S.Cohort_Month, M.Activity_Month
        ) AS Cohort_Index,

        S.Cohort_Size,

        COALESCE(A.Active_Customers, 0) AS Active_Customers,
        COALESCE(A.Total_Orders, 0) AS Total_Orders,
        COALESCE(A.Total_Units, 0) AS Total_Units,
        COALESCE(A.Monthly_Revenue, 0) AS Monthly_Revenue

    FROM Cohort_Sizes S
    CROSS JOIN Observation_Months M

    LEFT JOIN Monthly_Activity A
        ON S.Cohort_Month = A.Cohort_Month
        AND M.Activity_Month = A.Activity_Month

    WHERE M.Activity_Month >= S.Cohort_Month
),

Cumulative_Metrics AS
(
    SELECT
        *,

        SUM(Monthly_Revenue) OVER(
            PARTITION BY Cohort_Month
            ORDER BY Activity_Month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Cumulative_Revenue

    FROM Cohort_Grid
)

SELECT
    Cohort_Month,
    Activity_Month,
    Cohort_Index,

    CONCAT('Month ', Cohort_Index) AS Cohort_Index_Label,

    Cohort_Size,
    Active_Customers,

    Cohort_Size - Active_Customers AS Non_Active_Customers,

    ROUND(
        Active_Customers * 100.0 /
        NULLIF(Cohort_Size, 0), 2
    ) AS Retention_Rate,

    Total_Orders,
    Total_Units,

    ROUND(Monthly_Revenue, 2) AS Monthly_Revenue,

    ROUND(
        Monthly_Revenue / NULLIF(Active_Customers, 0), 2
    ) AS Revenue_Per_Active_Customer,

    ROUND(
        Monthly_Revenue / NULLIF(Total_Orders, 0), 2
    ) AS Average_Order_Value,

    ROUND(Cumulative_Revenue, 2) AS Cumulative_Revenue,

    ROUND(
        Cumulative_Revenue / NULLIF(Cohort_Size, 0), 2
    ) AS Cumulative_Revenue_Per_Customer,

    CASE
        WHEN Activity_Month = '2011-12-01'
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status,

    CASE
        WHEN Activity_Month = '2011-12-01'
            THEN 1
        ELSE 0
    END AS Partial_Month_Flag

FROM Cumulative_Metrics;

-- Step 7.10.10: Validate Tableau-Ready Cohort Retention View

SELECT
    COUNT(*) AS Total_Rows,

    COUNT(DISTINCT Cohort_Month) AS Total_Cohorts,

    COUNT(DISTINCT Activity_Month) AS Observation_Months,

    MIN(Cohort_Index) AS Minimum_Cohort_Index,

    MAX(Cohort_Index) AS Maximum_Cohort_Index,

    SUM(CASE WHEN Cohort_Index = 0
        THEN Cohort_Size ELSE 0 END) AS Total_Customers,

    SUM(Total_Orders) AS Total_Orders,

    SUM(Total_Units) AS Total_Units,

    ROUND(SUM(Monthly_Revenue), 2) AS Total_Revenue,

    SUM(Partial_Month_Flag) AS Partial_Month_Rows,

    SUM(CASE WHEN Partial_Month_Flag = 0
        THEN 1 ELSE 0 END) AS Complete_Month_Rows,

    SUM(CASE WHEN Cohort_Index = 0
        AND Retention_Rate <> 100
        THEN 1 ELSE 0 END) AS Invalid_Month_Zero,

    SUM(CASE WHEN Retention_Rate < 0
        OR Retention_Rate > 100
        OR Retention_Rate IS NULL
        THEN 1 ELSE 0 END) AS Invalid_Retention_Rates,

    SUM(CASE WHEN Active_Customers > Cohort_Size
        OR Active_Customers < 0
        THEN 1 ELSE 0 END) AS Invalid_Customer_Counts,

    SUM(CASE WHEN Activity_Month < Cohort_Month
        OR Activity_Month > '2011-12-01'
        THEN 1 ELSE 0 END) AS Invalid_Observation_Months,

    COUNT(*) - COUNT(DISTINCT Cohort_Month, Activity_Month)
        AS Duplicate_Cohort_Rows

FROM vw_cohort_retention;

-- Step 7.11.1: Validate Cancellation Analysis Baseline
-- Cancellation value represents recorded cancellation amounts,
-- not confirmed refunds

SELECT
    COUNT(*) AS Total_Cancellation_Records,

    COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,

    COUNT(DISTINCT CustomerID) AS Identified_Customers,

    SUM(CASE WHEN CustomerID IS NOT NULL
        THEN 1 ELSE 0 END) AS Identified_Cancellation_Records,

    SUM(CASE WHEN CustomerID IS NULL
        THEN 1 ELSE 0 END) AS Anonymous_Cancellation_Records,

    ABS(SUM(Quantity)) AS Total_Cancelled_Units,

    ROUND(ABS(SUM(Transaction_Amount)), 2)
        AS Total_Cancellation_Value,

    MIN(Order_Date) AS Earliest_Cancellation_Date,

    MAX(Order_Date) AS Latest_Cancellation_Date,

    SUM(CASE WHEN Quantity >= 0
        THEN 1 ELSE 0 END) AS Invalid_Cancellation_Quantity,

    SUM(CASE WHEN Transaction_Amount > 0
        THEN 1 ELSE 0 END) AS Positive_Cancellation_Amounts

FROM vw_cancellation_transactions;

-- Step 7.11.2: Analyse Monthly Cancellation Trends
-- Cancellation-to-sales value ratio is not an order cancellation rate
-- December 2011 contains partial-month data

WITH Monthly_Sales AS
(
    SELECT
        Year_Month_Number,
        Month_Year,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders,
        SUM(Transaction_Amount) AS Gross_Revenue
    FROM vw_sales_transactions
    GROUP BY Year_Month_Number, Month_Year
),

Monthly_Cancellations AS
(
    SELECT
        Year_Month_Number,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        COUNT(DISTINCT CustomerID) AS Customers_With_Cancellations,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    GROUP BY Year_Month_Number
)

SELECT
    S.Month_Year,
    S.Total_Orders,

    ROUND(S.Gross_Revenue, 2) AS Gross_Revenue,

    COALESCE(C.Cancellation_Records, 0)
        AS Cancellation_Records,

    COALESCE(C.Cancellation_Invoices, 0)
        AS Cancellation_Invoices,

    COALESCE(C.Customers_With_Cancellations, 0)
        AS Customers_With_Cancellations,

    COALESCE(C.Cancelled_Units, 0) AS Cancelled_Units,

    ROUND(COALESCE(C.Cancellation_Value, 0), 2)
        AS Cancellation_Value,

    ROUND(
        COALESCE(C.Cancellation_Value, 0) * 100.0 /
        NULLIF(S.Gross_Revenue, 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        S.Gross_Revenue - COALESCE(C.Cancellation_Value, 0), 2
    ) AS Revenue_After_Recorded_Cancellations,

    CASE
        WHEN S.Year_Month_Number = 201112
            THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Observation_Status

FROM Monthly_Sales S
LEFT JOIN Monthly_Cancellations C
    ON S.Year_Month_Number = C.Year_Month_Number

ORDER BY S.Year_Month_Number;

-- Step 7.11.3: Analyse Country-Level Cancellation Performance
-- Cancellation-to-sales value ratio is not an order cancellation rate

WITH Country_Sales AS
(
    SELECT
        Country,
        COUNT(DISTINCT InvoiceNo) AS Total_Orders,
        SUM(Transaction_Amount) AS Gross_Revenue
    FROM vw_sales_transactions
    GROUP BY Country
),

Country_Cancellations AS
(
    SELECT
        Country,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        COUNT(DISTINCT CustomerID) AS Customers_With_Cancellations,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    GROUP BY Country
),

All_Countries AS
(
    SELECT Country FROM Country_Sales
    UNION
    SELECT Country FROM Country_Cancellations
)

SELECT
    A.Country,

    COALESCE(S.Total_Orders, 0) AS Total_Orders,

    ROUND(COALESCE(S.Gross_Revenue, 0), 2)
        AS Gross_Revenue,

    COALESCE(C.Cancellation_Records, 0)
        AS Cancellation_Records,

    COALESCE(C.Cancellation_Invoices, 0)
        AS Cancellation_Invoices,

    COALESCE(C.Customers_With_Cancellations, 0)
        AS Customers_With_Cancellations,

    COALESCE(C.Cancelled_Units, 0) AS Cancelled_Units,

    ROUND(COALESCE(C.Cancellation_Value, 0), 2)
        AS Cancellation_Value,

    ROUND(
        COALESCE(C.Cancellation_Value, 0) * 100.0 /
        NULLIF(S.Gross_Revenue, 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        COALESCE(C.Cancellation_Value, 0) * 100.0 /
        NULLIF(SUM(COALESCE(C.Cancellation_Value, 0))
            OVER(), 0), 2
    ) AS Cancellation_Value_Contribution,

    ROUND(
        COALESCE(S.Gross_Revenue, 0) -
        COALESCE(C.Cancellation_Value, 0), 2
    ) AS Revenue_After_Recorded_Cancellations

FROM All_Countries A
LEFT JOIN Country_Sales S
    ON A.Country = S.Country
LEFT JOIN Country_Cancellations C
    ON A.Country = C.Country

ORDER BY Cancellation_Value DESC;

-- Step 7.11.4: Identify Top 20 Stock Codes by Cancellation Value
-- Exclude previously identified non-merchandise stock codes

WITH Product_Sales AS
(
    SELECT
        StockCode,
        MAX(Description) AS Product_Description,
        SUM(Quantity) AS Units_Sold,
        SUM(Transaction_Amount) AS Gross_Revenue
    FROM vw_sales_transactions
    GROUP BY StockCode
),

Product_Cancellations AS
(
    SELECT
        StockCode,
        MAX(Description) AS Product_Description,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    WHERE StockCode NOT IN
    (
        'POST', 'DOT', 'M', 'C2',
        'BANK CHARGES', 'AMAZONFEE', 'S', 'B'
    )
    GROUP BY StockCode
)

SELECT
    C.StockCode,

    COALESCE(S.Product_Description, C.Product_Description)
        AS Product_Description,

    COALESCE(S.Units_Sold, 0) AS Units_Sold,

    C.Cancelled_Units,
    C.Cancellation_Records,
    C.Cancellation_Invoices,

    ROUND(COALESCE(S.Gross_Revenue, 0), 2)
        AS Gross_Revenue,

    ROUND(C.Cancellation_Value, 2)
        AS Cancellation_Value,

    ROUND(
        C.Cancelled_Units * 100.0 /
        NULLIF(S.Units_Sold, 0), 2
    ) AS Cancelled_To_Sold_Units_Percentage,

    ROUND(
        C.Cancellation_Value * 100.0 /
        NULLIF(S.Gross_Revenue, 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        C.Cancellation_Value * 100.0 /
        NULLIF(SUM(C.Cancellation_Value) OVER(), 0), 2
    ) AS Cancellation_Value_Contribution

FROM Product_Cancellations C
LEFT JOIN Product_Sales S
    ON C.StockCode = S.StockCode

ORDER BY C.Cancellation_Value DESC, C.StockCode
LIMIT 20;

-- Step 7.11.5: Analyse Customer-Level Cancellation Behaviour
-- Include all recorded cancellation types at customer level

WITH Customer_Cancellations AS
(
    SELECT
        CustomerID,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)

SELECT
    C.CustomerID,

    COALESCE(R.Total_Orders, 0) AS Total_Orders,

    ROUND(COALESCE(R.Total_Revenue, 0), 2)
        AS Gross_Revenue,

    C.Cancellation_Records,
    C.Cancellation_Invoices,
    C.Cancelled_Units,

    ROUND(C.Cancellation_Value, 2)
        AS Cancellation_Value,

    ROUND(
        C.Cancellation_Value * 100.0 /
        NULLIF(R.Total_Revenue, 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        COALESCE(R.Total_Revenue, 0) -
        C.Cancellation_Value, 2
    ) AS Revenue_After_Recorded_Cancellations,

    COALESCE(R.Customer_Type, 'No Valid Purchase')
        AS Customer_Type,

    COALESCE(R.Customer_Value_Segment, 'Unclassified')
        AS Customer_Value_Segment,

    COALESCE(R.RFM_Segment, 'Unclassified')
        AS RFM_Segment

FROM Customer_Cancellations C
LEFT JOIN vw_customer_risk R
    ON C.CustomerID = R.CustomerID

ORDER BY C.Cancellation_Value DESC, C.CustomerID
LIMIT 20;

-- Step 7.11.6: Analyse Cancellation Impact by Customer Value Segment
-- Segments are based on gross purchase revenue
-- Revenue after recorded cancellations is not confirmed net revenue

WITH Customer_Cancellations AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)

SELECT
    R.Customer_Value_Segment,

    COUNT(*) AS Total_Customers,

    COUNT(C.CustomerID) AS Customers_With_Cancellations,

    ROUND(
        COUNT(C.CustomerID) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS Customer_Cancellation_Incidence,

    SUM(R.Total_Orders) AS Total_Orders,

    SUM(COALESCE(C.Cancellation_Invoices, 0))
        AS Cancellation_Invoices,

    ROUND(SUM(R.Total_Revenue), 2) AS Gross_Revenue,

    ROUND(SUM(COALESCE(C.Cancellation_Value, 0)), 2)
        AS Cancellation_Value,

    ROUND(
        SUM(COALESCE(C.Cancellation_Value, 0)) * 100.0 /
        NULLIF(SUM(R.Total_Revenue), 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        SUM(R.Total_Revenue) -
        SUM(COALESCE(C.Cancellation_Value, 0)), 2
    ) AS Revenue_After_Recorded_Cancellations,

    ROUND(
        SUM(COALESCE(C.Cancellation_Value, 0)) /
        NULLIF(COUNT(C.CustomerID), 0), 2
    ) AS Avg_Cancellation_Value_Per_Affected_Customer

FROM vw_customer_risk R
LEFT JOIN Customer_Cancellations C
    ON R.CustomerID = C.CustomerID

GROUP BY
    R.Customer_Value_Segment,
    R.Value_Sort_Order

ORDER BY R.Value_Sort_Order;

-- Step 7.11.7: Analyse Cancellation Impact by RFM Segment
-- RFM segments are based on gross purchase behaviour

WITH Customer_Cancellations AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)

SELECT
    R.RFM_Segment,

    COUNT(*) AS Total_Customers,

    COUNT(C.CustomerID) AS Customers_With_Cancellations,

    ROUND(
        COUNT(C.CustomerID) * 100.0 /
        NULLIF(COUNT(*), 0), 2
    ) AS Customer_Cancellation_Incidence,

    SUM(R.Total_Orders) AS Total_Orders,

    SUM(COALESCE(C.Cancellation_Invoices, 0))
        AS Cancellation_Invoices,

    ROUND(SUM(R.Total_Revenue), 2) AS Gross_Revenue,

    ROUND(SUM(COALESCE(C.Cancellation_Value, 0)), 2)
        AS Cancellation_Value,

    ROUND(
        SUM(COALESCE(C.Cancellation_Value, 0)) * 100.0 /
        NULLIF(SUM(R.Total_Revenue), 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        SUM(R.Total_Revenue) -
        SUM(COALESCE(C.Cancellation_Value, 0)), 2
    ) AS Revenue_After_Recorded_Cancellations,

    ROUND(
        SUM(COALESCE(C.Cancellation_Value, 0)) /
        NULLIF(COUNT(C.CustomerID), 0), 2
    ) AS Avg_Cancellation_Value_Per_Affected_Customer

FROM vw_customer_risk R
LEFT JOIN Customer_Cancellations C
    ON R.CustomerID = C.CustomerID

GROUP BY
    R.RFM_Segment,
    R.RFM_Sort_Order

ORDER BY R.RFM_Sort_Order;

-- Step 7.11.8: Analyse Cancellation Revenue Concentration
-- Compare identified, anonymous and unmatched customer cancellations

WITH Customer_Cancellations AS
(
    SELECT
        CustomerID,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value
    FROM vw_cancellation_transactions
    GROUP BY CustomerID
),

Cancellation_Classification AS
(
    SELECT
        C.*,

        CASE
            WHEN C.CustomerID IS NULL
                THEN 'Anonymous Customers'
            WHEN R.CustomerID IS NULL
                THEN 'Identified - No Valid Purchase'
            ELSE 'Identified - Valid Purchase'
        END AS Customer_Category

    FROM Customer_Cancellations C
    LEFT JOIN vw_customer_risk R
        ON C.CustomerID = R.CustomerID
)

SELECT
    Customer_Category,

    COUNT(DISTINCT CustomerID) AS Identified_Customers,

    SUM(Cancellation_Records) AS Cancellation_Records,

    SUM(Cancellation_Invoices) AS Cancellation_Invoices,

    SUM(Cancelled_Units) AS Cancelled_Units,

    ROUND(SUM(Cancellation_Value), 2)
        AS Cancellation_Value,

    ROUND(
        SUM(Cancellation_Value) * 100.0 /
        NULLIF(SUM(SUM(Cancellation_Value)) OVER(), 0), 2
    ) AS Cancellation_Value_Contribution

FROM Cancellation_Classification

GROUP BY Customer_Category

ORDER BY Cancellation_Value DESC;

-- Step 7.11.9: Investigate High-Value Customer Cancellation Transactions
-- Compare purchases and cancellations for exceptional customers
-- Matching amounts alone do not establish invoice-level linkage

SELECT
    CustomerID,
    InvoiceNo,
    InvoiceDate,
    StockCode,
    Description,
    Quantity,
    UnitPrice,
    ROUND(Transaction_Amount, 2) AS Transaction_Amount,
    Transaction_Status,
    Purchase_Status

FROM ecommerce_transactions

WHERE CustomerID IN ('16446', '12346')

AND (
    Purchase_Status = 'Valid Purchase'
    OR Transaction_Status = 'Cancelled'
)

ORDER BY CustomerID, InvoiceDate, InvoiceNo;

-- Step 7.11.10: Create Customer-Level Cancellation Analysis View
-- Retain gross-revenue-based RFM and customer value segments
-- Adjusted revenue is not confirmed net revenue

CREATE OR REPLACE VIEW vw_customer_cancellation_analysis AS

WITH Customer_Cancellations AS
(
    SELECT
        CustomerID,
        COUNT(*) AS Cancellation_Records,
        COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
        ABS(SUM(Quantity)) AS Cancelled_Units,
        ABS(SUM(Transaction_Amount)) AS Cancellation_Value,
        MIN(Order_Date) AS First_Cancellation_Date,
        MAX(Order_Date) AS Last_Cancellation_Date
    FROM vw_cancellation_transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)

SELECT
    R.*,

    COALESCE(C.Cancellation_Records, 0)
        AS Cancellation_Records,

    COALESCE(C.Cancellation_Invoices, 0)
        AS Cancellation_Invoices,

    COALESCE(C.Cancelled_Units, 0)
        AS Cancelled_Units,

    ROUND(COALESCE(C.Cancellation_Value, 0), 2)
        AS Cancellation_Value,

    C.First_Cancellation_Date,
    C.Last_Cancellation_Date,

    CASE
        WHEN C.CustomerID IS NOT NULL THEN 1
        ELSE 0
    END AS Cancellation_Flag,

    ROUND(
        COALESCE(C.Cancellation_Value, 0) * 100.0 /
        NULLIF(R.Total_Revenue, 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        R.Total_Revenue -
        COALESCE(C.Cancellation_Value, 0), 2
    ) AS Revenue_After_Recorded_Cancellations,

    CASE
        WHEN C.CustomerID IS NULL
            THEN 'No Cancellation'
        WHEN C.Cancellation_Value = 0
            THEN 'Zero-Value Cancellation'
        WHEN C.Cancellation_Value >= R.Total_Revenue
            THEN 'Full or Excess Value'
        WHEN C.Cancellation_Value >= R.Total_Revenue * 0.50
            THEN 'High Impact'
        WHEN C.Cancellation_Value >= R.Total_Revenue * 0.20
            THEN 'Moderate Impact'
        ELSE 'Low Impact'
    END AS Cancellation_Impact_Category

FROM vw_customer_risk R
LEFT JOIN Customer_Cancellations C
    ON R.CustomerID = C.CustomerID;
    
-- Step 7.11.11: Validate Customer-Level Cancellation Analysis View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    SUM(CASE WHEN Cancellation_Flag = 0
        THEN 1 ELSE 0 END) AS Customers_Without_Cancellations,

    SUM(Cancellation_Records) AS Total_Cancellation_Records,

    SUM(Cancellation_Invoices) AS Total_Cancellation_Invoices,

    SUM(Cancelled_Units) AS Total_Cancelled_Units,

    ROUND(SUM(Total_Revenue), 2) AS Gross_Revenue,

    ROUND(SUM(Cancellation_Value), 2) AS Cancellation_Value,

    ROUND(SUM(Revenue_After_Recorded_Cancellations), 2)
        AS Revenue_After_Recorded_Cancellations,

    SUM(CASE WHEN Cancellation_Value < 0
        THEN 1 ELSE 0 END) AS Invalid_Cancellation_Values,

    SUM(CASE WHEN Cancellation_Flag <>
        CASE WHEN Cancellation_Records > 0 THEN 1 ELSE 0 END
        THEN 1 ELSE 0 END) AS Invalid_Cancellation_Flags,

    SUM(CASE WHEN ABS(
        Revenue_After_Recorded_Cancellations -
        (Total_Revenue - Cancellation_Value)
        ) > 0.01
        THEN 1 ELSE 0 END) AS Revenue_Calculation_Errors,

    SUM(CASE WHEN Cancellation_Impact_Category IS NULL
        THEN 1 ELSE 0 END) AS Missing_Impact_Categories,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customer_Records

FROM vw_customer_cancellation_analysis;

-- Step 7.12.1: Analyse Customer Prioritisation Baseline
-- Historical revenue is not guaranteed recoverable revenue

SELECT
    Reactivation_Priority,

    COUNT(*) AS Total_Customers,

    SUM(High_Value_Flag) AS High_Value_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    SUM(Total_Orders) AS Total_Orders,

    ROUND(AVG(Recency_Days), 2) AS Average_Recency_Days,

    ROUND(SUM(Total_Revenue), 2) AS Gross_Revenue,

    ROUND(SUM(Cancellation_Value), 2) AS Cancellation_Value,

    ROUND(SUM(Revenue_After_Recorded_Cancellations), 2)
        AS Revenue_After_Recorded_Cancellations,

    ROUND(
        SUM(Cancellation_Value) * 100.0 /
        NULLIF(SUM(Total_Revenue), 0), 2
    ) AS Cancellation_To_Sales_Value_Percentage,

    ROUND(
        AVG(Revenue_After_Recorded_Cancellations), 2
    ) AS Adjusted_Revenue_Per_Customer

FROM vw_customer_cancellation_analysis

GROUP BY
    Reactivation_Priority,
    Reactivation_Sort_Order

ORDER BY Reactivation_Sort_Order;

-- Step 7.12.2: Define Cancellation-Adjusted Customer Prioritisation
-- Customers with cancellation value of 50% or more require review
-- The 50% threshold is a business-rule assumption

WITH Customer_Priorities AS
(
    SELECT
        *,

        CASE
            WHEN Inactive_Flag = 1
                AND Cancellation_To_Sales_Value_Percentage >= 50
                THEN 'Review Before Reactivation'

            WHEN Reactivation_Priority = 'Priority 1 - Very High'
                THEN 'Priority 1 - Personalised Reactivation'

            WHEN Reactivation_Priority = 'Priority 2 - High'
                THEN 'Priority 2 - Targeted Win-Back'

            WHEN Reactivation_Priority = 'Priority 3 - Medium'
                THEN 'Priority 3 - Nurture Campaign'

            WHEN Reactivation_Priority = 'Priority 4 - Low'
                THEN 'Priority 4 - Low-Cost Campaign'

            WHEN Inactive_Flag = 0
                THEN 'Retain and Develop'

            ELSE 'Unknown'
        END AS Recommended_Customer_Action

    FROM vw_customer_cancellation_analysis
)

SELECT
    Recommended_Customer_Action,

    COUNT(*) AS Total_Customers,

    SUM(High_Value_Flag) AS High_Value_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    ROUND(AVG(Recency_Days), 2) AS Average_Recency_Days,

    ROUND(SUM(Total_Revenue), 2) AS Gross_Revenue,

    ROUND(SUM(Cancellation_Value), 2) AS Cancellation_Value,

    ROUND(SUM(Revenue_After_Recorded_Cancellations), 2)
        AS Adjusted_Historical_Revenue,

    ROUND(
        AVG(Revenue_After_Recorded_Cancellations), 2
    ) AS Adjusted_Revenue_Per_Customer

FROM Customer_Priorities

GROUP BY Recommended_Customer_Action

ORDER BY
    CASE Recommended_Customer_Action
        WHEN 'Review Before Reactivation' THEN 1
        WHEN 'Priority 1 - Personalised Reactivation' THEN 2
        WHEN 'Priority 2 - Targeted Win-Back' THEN 3
        WHEN 'Priority 3 - Nurture Campaign' THEN 4
        WHEN 'Priority 4 - Low-Cost Campaign' THEN 5
        WHEN 'Retain and Develop' THEN 6
        ELSE 7
    END;
    
-- Step 7.12.3: Rank Customers for Targeted Reactivation
-- Exclude active customers and high-impact cancellation cases
-- Rank by existing priority, adjusted historical revenue and recency

WITH Ranked_Customers AS
(
    SELECT
        CustomerID,
        Reactivation_Priority,
        Reactivation_Sort_Order,
        Customer_Value_Segment,
        RFM_Segment,
        Customer_Type,
        Recency_Days,
        Total_Orders,
        Total_Revenue,
        Cancellation_Value,
        Cancellation_To_Sales_Value_Percentage,
        Revenue_After_Recorded_Cancellations,

        ROW_NUMBER() OVER(
            ORDER BY
                Reactivation_Sort_Order ASC,
                Revenue_After_Recorded_Cancellations DESC,
                Recency_Days ASC,
                CustomerID ASC
        ) AS Reactivation_Rank

    FROM vw_customer_cancellation_analysis

    WHERE Inactive_Flag = 1
        AND Cancellation_To_Sales_Value_Percentage < 50
        AND Revenue_After_Recorded_Cancellations > 0
)

SELECT
    Reactivation_Rank,
    CustomerID,
    Reactivation_Priority,
    Customer_Value_Segment,
    RFM_Segment,
    Customer_Type,
    Recency_Days,
    Total_Orders,
    Total_Revenue,
    Cancellation_Value,
    Cancellation_To_Sales_Value_Percentage,
    Revenue_After_Recorded_Cancellations

FROM Ranked_Customers

ORDER BY Reactivation_Rank
LIMIT 20;

-- Step 7.12.4: Create Customer Prioritisation and Action View
-- Rule-based recommendations, not predictive customer scoring
-- Cancellation review threshold: 50% of gross revenue

CREATE OR REPLACE VIEW vw_customer_prioritisation AS

WITH Customer_Actions AS
(
    SELECT
        *,

        CASE
            WHEN Inactive_Flag = 1
                AND Cancellation_To_Sales_Value_Percentage >= 50
                THEN 'Review Before Reactivation'

            WHEN Reactivation_Priority = 'Priority 1 - Very High'
                THEN 'Priority 1 - Personalised Reactivation'

            WHEN Reactivation_Priority = 'Priority 2 - High'
                THEN 'Priority 2 - Targeted Win-Back'

            WHEN Reactivation_Priority = 'Priority 3 - Medium'
                THEN 'Priority 3 - Nurture Campaign'

            WHEN Reactivation_Priority = 'Priority 4 - Low'
                THEN 'Priority 4 - Low-Cost Campaign'

            WHEN Inactive_Flag = 0
                THEN 'Retain and Develop'

            ELSE 'Unknown'
        END AS Recommended_Customer_Action,

        CASE
            WHEN Inactive_Flag = 1
                AND Cancellation_To_Sales_Value_Percentage >= 50
                THEN 1
            ELSE 0
        END AS Cancellation_Review_Flag,

        CASE
            WHEN Inactive_Flag = 1
                AND Cancellation_To_Sales_Value_Percentage < 50
                AND Revenue_After_Recorded_Cancellations > 0
                THEN 1
            ELSE 0
        END AS Reactivation_Eligible_Flag

    FROM vw_customer_cancellation_analysis
),

Ranked_Customers AS
(
    SELECT
        CustomerID,

        ROW_NUMBER() OVER(
            ORDER BY
                Reactivation_Sort_Order ASC,
                Revenue_After_Recorded_Cancellations DESC,
                Recency_Days ASC,
                CustomerID ASC
        ) AS Reactivation_Rank

    FROM Customer_Actions
    WHERE Reactivation_Eligible_Flag = 1
)

SELECT
    A.*,

    R.Reactivation_Rank,

    CASE A.Recommended_Customer_Action
        WHEN 'Review Before Reactivation' THEN 1
        WHEN 'Priority 1 - Personalised Reactivation' THEN 2
        WHEN 'Priority 2 - Targeted Win-Back' THEN 3
        WHEN 'Priority 3 - Nurture Campaign' THEN 4
        WHEN 'Priority 4 - Low-Cost Campaign' THEN 5
        WHEN 'Retain and Develop' THEN 6
        ELSE 7
    END AS Action_Sort_Order,

    CASE
        WHEN A.Reactivation_Eligible_Flag = 1
            THEN A.Revenue_After_Recorded_Cancellations
        ELSE 0
    END AS Eligible_Adjusted_Historical_Revenue

FROM Customer_Actions A
LEFT JOIN Ranked_Customers R
    ON A.CustomerID = R.CustomerID;

-- Step 7.12.5: Validate Customer Prioritisation View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    COUNT(DISTINCT Recommended_Customer_Action)
        AS Total_Action_Categories,

    SUM(Inactive_Flag) AS Inactive_Customers,

    SUM(Cancellation_Review_Flag)
        AS Customers_Requiring_Review,

    SUM(Reactivation_Eligible_Flag)
        AS Eligible_Reactivation_Customers,

    COUNT(Reactivation_Rank) AS Ranked_Customers,

    COUNT(DISTINCT Reactivation_Rank) AS Unique_Ranks,

    MIN(Reactivation_Rank) AS Minimum_Rank,

    MAX(Reactivation_Rank) AS Maximum_Rank,

    ROUND(SUM(Eligible_Adjusted_Historical_Revenue), 2)
        AS Eligible_Adjusted_Historical_Revenue,

    SUM(CASE
        WHEN Cancellation_Review_Flag = 1
            AND Reactivation_Eligible_Flag = 1
        THEN 1 ELSE 0
    END) AS Conflicting_Priority_Flags,

    SUM(CASE
        WHEN Inactive_Flag = 0
            AND Reactivation_Eligible_Flag = 1
        THEN 1 ELSE 0
    END) AS Invalid_Active_Customers,

    SUM(CASE
        WHEN Reactivation_Eligible_Flag = 1
            AND Reactivation_Rank IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Ranks,

    SUM(CASE
        WHEN Reactivation_Eligible_Flag = 0
            AND Reactivation_Rank IS NOT NULL
        THEN 1 ELSE 0
    END) AS Invalid_Ranks,

    SUM(CASE
        WHEN Recommended_Customer_Action IS NULL
            OR Recommended_Customer_Action = 'Unknown'
        THEN 1 ELSE 0
    END) AS Invalid_Action_Categories,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customer_Records

FROM vw_customer_prioritisation;

-- Step 7.13.1: Create Tableau-Ready Sales Transactions View
-- Grain: One row per valid purchase transaction line
-- Non-merchandise classification uses 10 identified stock codes

CREATE OR REPLACE VIEW vw_tableau_sales AS

SELECT
    S.*,

    CASE
        WHEN StockCode IN (
            'POST', 'DOT', 'M', 'C2',
            'BANK CHARGES', 'AMAZONFEE',
            'S', 'B', 'D', 'CRUK'
        ) THEN 'Non-Merchandise'
        ELSE 'Merchandise'
    END AS Product_Category,

    CASE
        WHEN CustomerID IS NOT NULL THEN 1
        ELSE 0
    END AS Identified_Customer_Flag,

    CASE
        WHEN CustomerID IS NULL THEN 1
        ELSE 0
    END AS Anonymous_Customer_Flag,

    CASE
        WHEN Country = 'United Kingdom' THEN 'Domestic'
        ELSE 'International'
    END AS Market_Category,

    CASE
        WHEN Order_Hour BETWEEN 6 AND 11 THEN 'Morning'
        WHEN Order_Hour BETWEEN 12 AND 16 THEN 'Afternoon'
        WHEN Order_Hour BETWEEN 17 AND 21 THEN 'Evening'
        ELSE 'Night'
    END AS Time_Slot,

    CASE
        WHEN Year_Month_Number = 201112 THEN 1
        ELSE 0
    END AS Partial_Month_Flag

FROM vw_sales_transactions S;

-- Step 7.13.2: Validate Tableau-Ready Sales Transactions View

SELECT
    COUNT(*) AS Total_Transaction_Records,

    COUNT(DISTINCT InvoiceNo) AS Total_Orders,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    SUM(Quantity) AS Total_Units,

    ROUND(SUM(Transaction_Amount), 2) AS Gross_Revenue,

    SUM(Identified_Customer_Flag) AS Identified_Records,

    SUM(Anonymous_Customer_Flag) AS Anonymous_Records,

    ROUND(SUM(CASE
        WHEN Product_Category = 'Merchandise'
        THEN Transaction_Amount ELSE 0
    END), 2) AS Merchandise_Revenue,

    ROUND(SUM(CASE
        WHEN Product_Category = 'Non-Merchandise'
        THEN Transaction_Amount ELSE 0
    END), 2) AS Non_Merchandise_Revenue,

    COUNT(DISTINCT Market_Category) AS Market_Categories,

    COUNT(DISTINCT Time_Slot) AS Time_Slot_Categories,

    SUM(Partial_Month_Flag) AS Partial_Month_Records,

    SUM(CASE
        WHEN WEEKDAY(Order_Date) = 5
        THEN 1 ELSE 0
    END) AS Saturday_Records,

    SUM(CASE
        WHEN Identified_Customer_Flag +
             Anonymous_Customer_Flag <> 1
        THEN 1 ELSE 0
    END) AS Invalid_Customer_Flags,

    SUM(CASE
        WHEN Purchase_Status <> 'Valid Purchase'
        THEN 1 ELSE 0
    END) AS Invalid_Purchase_Records

FROM vw_tableau_sales;

-- Step 7.13.3: Create Tableau-Ready Customer Analysis View
-- Grain: One row per identified purchasing customer

CREATE OR REPLACE VIEW vw_tableau_customers AS

SELECT
    P.*,

    S.Second_Purchase_Date,

    S.Days_To_Second_Purchase,

    S.Purchase_Interval_Segment,

    S.Interval_Sort_Order,

    CAST(
        DATE_FORMAT(P.First_Purchase_Date, '%Y-%m-01')
        AS DATE
    ) AS Cohort_Month,

    CASE
        WHEN P.Total_Orders >= 2 THEN 1
        ELSE 0
    END AS Repeat_Customer_Flag,

    CASE
        WHEN P.Total_Orders = 1 THEN 1
        ELSE 0
    END AS One_Time_Customer_Flag,

    CASE
        WHEN P.Inactive_Flag = 0 THEN 1
        ELSE 0
    END AS Active_Customer_Flag

FROM vw_customer_prioritisation P

LEFT JOIN vw_customer_second_purchase S
    ON P.CustomerID = S.CustomerID;
    
-- Step 7.13.4: Validate Tableau-Ready Customer Analysis View

SELECT
    COUNT(*) AS Total_Customers,

    COUNT(DISTINCT CustomerID) AS Unique_Customers,

    SUM(Total_Orders) AS Total_Orders,

    SUM(Total_Units_Purchased) AS Total_Units,

    ROUND(SUM(Total_Revenue), 2) AS Gross_Revenue,

    SUM(Repeat_Customer_Flag) AS Repeat_Customers,

    SUM(One_Time_Customer_Flag) AS One_Time_Customers,

    SUM(Active_Customer_Flag) AS Active_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    COUNT(Second_Purchase_Date) AS Second_Purchase_Customers,

    ROUND(AVG(Days_To_Second_Purchase), 2)
        AS Average_Days_To_Second_Purchase,

    COUNT(DISTINCT Cohort_Month) AS Total_Cohorts,

    COUNT(DISTINCT RFM_Segment) AS RFM_Segments,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations,

    SUM(Cancellation_Review_Flag) AS Customers_Requiring_Review,

    SUM(Reactivation_Eligible_Flag) AS Eligible_Customers,

    SUM(CASE
        WHEN Repeat_Customer_Flag + One_Time_Customer_Flag <> 1
        THEN 1 ELSE 0
    END) AS Invalid_Customer_Type_Flags,

    SUM(CASE
        WHEN Active_Customer_Flag + Inactive_Flag <> 1
        THEN 1 ELSE 0
    END) AS Invalid_Activity_Flags,

    SUM(CASE
        WHEN Repeat_Customer_Flag = 1
            AND Second_Purchase_Date IS NULL
        THEN 1 ELSE 0
    END) AS Missing_Second_Purchase_Dates,

    COUNT(*) - COUNT(DISTINCT CustomerID)
        AS Duplicate_Customer_Records

FROM vw_tableau_customers;

-- Step 7.13.5: Create Tableau-Ready Cohort Retention View
-- Grain: One row per cohort month and observed activity month

CREATE OR REPLACE VIEW vw_tableau_cohorts AS

SELECT
    C.*,

    DATE_FORMAT(Cohort_Month, '%b %Y')
        AS Cohort_Month_Label,

    DATE_FORMAT(Activity_Month, '%b %Y')
        AS Activity_Month_Label,

    EXTRACT(YEAR_MONTH FROM Cohort_Month)
        AS Cohort_Month_Sort,

    EXTRACT(YEAR_MONTH FROM Activity_Month)
        AS Activity_Month_Sort,

    CASE
        WHEN Cohort_Index = 0 THEN 'Acquisition Month'
        ELSE 'Retention Month'
    END AS Cohort_Activity_Type,

    CASE
        WHEN Partial_Month_Flag = 1 THEN 'Partial Month'
        ELSE 'Complete Month'
    END AS Month_Completeness,

    CASE
        WHEN Partial_Month_Flag = 0 THEN 1
        ELSE 0
    END AS Complete_Month_Flag

FROM vw_cohort_retention C;

-- Step 7.13.6: Validate Tableau-Ready Cohort Retention View

SELECT
    COUNT(*) AS Total_Cohort_Records,

    COUNT(DISTINCT Cohort_Month) AS Total_Cohorts,

    COUNT(DISTINCT Activity_Month) AS Total_Activity_Months,

    MIN(Cohort_Index) AS Minimum_Cohort_Index,

    MAX(Cohort_Index) AS Maximum_Cohort_Index,

    SUM(CASE
        WHEN Cohort_Index = 0 THEN Cohort_Size
        ELSE 0
    END) AS Total_Customers,

    SUM(Total_Orders) AS Total_Orders,

    SUM(Total_Units) AS Total_Units,

    ROUND(SUM(Monthly_Revenue), 2) AS Total_Revenue,

    SUM(Partial_Month_Flag) AS Partial_Month_Records,

    SUM(Complete_Month_Flag) AS Complete_Month_Records,

    SUM(CASE
        WHEN Cohort_Index = 0 AND Retention_Rate <> 100
        THEN 1 ELSE 0
    END) AS Invalid_Initial_Retention,

    SUM(CASE
        WHEN Retention_Rate < 0 OR Retention_Rate > 100
        THEN 1 ELSE 0
    END) AS Invalid_Retention_Rates,

    SUM(CASE
        WHEN Active_Customers > Cohort_Size
        THEN 1 ELSE 0
    END) AS Invalid_Active_Customers,

    SUM(CASE
        WHEN Activity_Month < Cohort_Month
        THEN 1 ELSE 0
    END) AS Invalid_Activity_Months,

    SUM(CASE
        WHEN Partial_Month_Flag + Complete_Month_Flag <> 1
        THEN 1 ELSE 0
    END) AS Invalid_Month_Flags,

    COUNT(*) -
    COUNT(DISTINCT Cohort_Month, Activity_Month)
        AS Duplicate_Cohort_Records

FROM vw_tableau_cohorts;

-- Step 7.13.7: Create Tableau-Ready Cancellation Transactions View
-- Grain: One row per recorded cancellation transaction line
-- Cancellation amounts are not confirmed refunds

CREATE OR REPLACE VIEW vw_tableau_cancellations AS

SELECT
    C.*,

    ABS(Quantity) AS Cancelled_Units,

    ABS(Transaction_Amount) AS Cancellation_Value,

    CASE
        WHEN StockCode IN (
            'POST', 'DOT', 'M', 'C2',
            'BANK CHARGES', 'AMAZONFEE',
            'S', 'B', 'D', 'CRUK'
        ) THEN 'Non-Merchandise'
        ELSE 'Merchandise'
    END AS Product_Category,

    CASE
        WHEN CustomerID IS NOT NULL THEN 1
        ELSE 0
    END AS Identified_Customer_Flag,

    CASE
        WHEN CustomerID IS NULL THEN 1
        ELSE 0
    END AS Anonymous_Customer_Flag,

    CASE
        WHEN Country = 'United Kingdom' THEN 'Domestic'
        ELSE 'International'
    END AS Market_Category,

    CASE
        WHEN Year_Month_Number = 201112 THEN 1
        ELSE 0
    END AS Partial_Month_Flag

FROM vw_cancellation_transactions C;

-- Step 7.13.8: Validate Tableau-Ready Cancellation Transactions View

SELECT
    COUNT(*) AS Total_Cancellation_Records,

    COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,

    COUNT(DISTINCT CustomerID) AS Identified_Customers,

    SUM(Cancelled_Units) AS Total_Cancelled_Units,

    ROUND(SUM(Cancellation_Value), 2)
        AS Total_Cancellation_Value,

    SUM(Identified_Customer_Flag) AS Identified_Records,

    SUM(Anonymous_Customer_Flag) AS Anonymous_Records,

    ROUND(SUM(CASE
        WHEN Product_Category = 'Merchandise'
        THEN Cancellation_Value ELSE 0
    END), 2) AS Merchandise_Cancellation_Value,

    ROUND(SUM(CASE
        WHEN Product_Category = 'Non-Merchandise'
        THEN Cancellation_Value ELSE 0
    END), 2) AS Non_Merchandise_Cancellation_Value,

    COUNT(DISTINCT Market_Category) AS Market_Categories,

    SUM(Partial_Month_Flag) AS Partial_Month_Records,

    SUM(CASE
        WHEN Cancelled_Units <= 0
        THEN 1 ELSE 0
    END) AS Invalid_Cancelled_Units,

    SUM(CASE
        WHEN Cancellation_Value < 0
        THEN 1 ELSE 0
    END) AS Invalid_Cancellation_Values,

    SUM(CASE
        WHEN Identified_Customer_Flag +
             Anonymous_Customer_Flag <> 1
        THEN 1 ELSE 0
    END) AS Invalid_Customer_Flags,

    SUM(CASE
        WHEN Transaction_Status <> 'Cancelled'
        THEN 1 ELSE 0
    END) AS Invalid_Cancellation_Records

FROM vw_tableau_cancellations;

-- Step 7.14.1: Verify All Tableau-Ready View Structures

SELECT
    TABLE_NAME AS View_Name,

    COUNT(*) AS Total_Columns

FROM INFORMATION_SCHEMA.COLUMNS

WHERE TABLE_SCHEMA = 'ecommerce_customer_retention'

AND TABLE_NAME IN (
    'vw_tableau_sales',
    'vw_tableau_customers',
    'vw_tableau_cohorts',
    'vw_tableau_cancellations'
)

GROUP BY TABLE_NAME

ORDER BY TABLE_NAME;

-- Step 7.14.2: Final Cross-View Revenue Reconciliation

WITH Revenue_Validation AS
(
    SELECT
        'Gross Sales Revenue' AS Metric,
        10642110.80 AS Expected_Value,
        ROUND(SUM(Transaction_Amount), 2) AS Actual_Value
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Identified Sales Revenue',
        8887208.89,
        ROUND(SUM(Transaction_Amount), 2)
    FROM vw_tableau_sales
    WHERE CustomerID IS NOT NULL

    UNION ALL

    SELECT
        'Anonymous Sales Revenue',
        1754901.91,
        ROUND(SUM(Transaction_Amount), 2)
    FROM vw_tableau_sales
    WHERE CustomerID IS NULL

    UNION ALL

    SELECT
        'Customer Analysis Revenue',
        8887208.89,
        ROUND(SUM(Total_Revenue), 2)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Cohort Analysis Revenue',
        8887208.89,
        ROUND(SUM(Monthly_Revenue), 2)
    FROM vw_tableau_cohorts

    UNION ALL

    SELECT
        'Total Cancellation Value',
        893979.73,
        ROUND(SUM(Cancellation_Value), 2)
    FROM vw_tableau_cancellations

    UNION ALL

    SELECT
        'Matched Customer Cancellation Value',
        598278.23,
        ROUND(SUM(Cancellation_Value), 2)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Customer Revenue After Recorded Cancellations',
        8288930.66,
        ROUND(SUM(Revenue_After_Recorded_Cancellations), 2)
    FROM vw_tableau_customers
)

SELECT
    Metric,
    Expected_Value,
    Actual_Value,

    ROUND(Actual_Value - Expected_Value, 2) AS Difference,

    CASE
        WHEN Actual_Value = Expected_Value THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Revenue_Validation;

-- Step 7.14.3: Final Cross-View Customer and Order Reconciliation

WITH Customer_Validation AS
(
    SELECT
        'Total Sales Orders' AS Metric,
        19960 AS Expected_Value,
        COUNT(DISTINCT InvoiceNo) AS Actual_Value
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Identified Customers',
        4338,
        COUNT(DISTINCT CustomerID)
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Identified Customer Orders',
        18532,
        COUNT(DISTINCT InvoiceNo)
    FROM vw_tableau_sales
    WHERE CustomerID IS NOT NULL

    UNION ALL

    SELECT
        'Customer Analysis Orders',
        18532,
        SUM(Total_Orders)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Repeat Customers',
        2845,
        SUM(Repeat_Customer_Flag)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'One-Time Customers',
        1493,
        SUM(One_Time_Customer_Flag)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Active Customers',
        2889,
        SUM(Active_Customer_Flag)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Inactive Customers',
        1449,
        SUM(Inactive_Flag)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Cohort Customers',
        4338,
        SUM(Cohort_Size)
    FROM vw_tableau_cohorts
    WHERE Cohort_Index = 0

    UNION ALL

    SELECT
        'Cohort Orders',
        18532,
        SUM(Total_Orders)
    FROM vw_tableau_cohorts

    UNION ALL

    SELECT
        'Cancellation Invoices',
        3836,
        COUNT(DISTINCT InvoiceNo)
    FROM vw_tableau_cancellations

    UNION ALL

    SELECT
        'Eligible Reactivation Customers',
        1428,
        SUM(Reactivation_Eligible_Flag)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Customers Requiring Cancellation Review',
        21,
        SUM(Cancellation_Review_Flag)
    FROM vw_tableau_customers
)

SELECT
    Metric,
    Expected_Value,
    Actual_Value,

    Actual_Value - Expected_Value AS Difference,

    CASE
        WHEN Actual_Value = Expected_Value THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Customer_Validation;

-- Step 7.14.4: Final Cross-View Record and Quantity Reconciliation

WITH Quantity_Validation AS
(
    SELECT
        'Sales Transaction Records' AS Metric,
        524878 AS Expected_Value,
        COUNT(*) AS Actual_Value
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Identified Transaction Records',
        392692,
        SUM(Identified_Customer_Flag)
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Anonymous Transaction Records',
        132186,
        SUM(Anonymous_Customer_Flag)
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Total Sales Units',
        5572420,
        SUM(Quantity)
    FROM vw_tableau_sales

    UNION ALL

    SELECT
        'Identified Customer Units',
        5152002,
        SUM(Quantity)
    FROM vw_tableau_sales
    WHERE CustomerID IS NOT NULL

    UNION ALL

    SELECT
        'Customer Analysis Units',
        5152002,
        SUM(Total_Units_Purchased)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Cohort Analysis Units',
        5152002,
        SUM(Total_Units)
    FROM vw_tableau_cohorts

    UNION ALL

    SELECT
        'Cancellation Transaction Records',
        9251,
        COUNT(*)
    FROM vw_tableau_cancellations

    UNION ALL

    SELECT
        'Total Cancelled Units',
        275560,
        SUM(Cancelled_Units)
    FROM vw_tableau_cancellations

    UNION ALL

    SELECT
        'Matched Customer Cancelled Units',
        272163,
        SUM(Cancelled_Units)
    FROM vw_tableau_customers

    UNION ALL

    SELECT
        'Cohort Analysis Records',
        91,
        COUNT(*)
    FROM vw_tableau_cohorts
)

SELECT
    Metric,
    Expected_Value,
    Actual_Value,

    Actual_Value - Expected_Value AS Difference,

    CASE
        WHEN Actual_Value = Expected_Value THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status

FROM Quantity_Validation;

-- Step 7.14.5: Final SQL Database Inventory

SELECT
    TABLE_NAME AS Object_Name,
    TABLE_TYPE AS Object_Type,

    CASE
        WHEN TABLE_NAME LIKE 'vw_tableau_%'
            THEN 'Tableau Data Source'
        WHEN TABLE_TYPE = 'VIEW'
            THEN 'Business Analysis View'
        WHEN TABLE_NAME = 'ecommerce_staging'
            THEN 'Staging Table'
        WHEN TABLE_NAME = 'ecommerce_transactions'
            THEN 'Master Transaction Table'
        ELSE 'Other'
    END AS Object_Purpose

FROM INFORMATION_SCHEMA.TABLES

WHERE TABLE_SCHEMA = 'ecommerce_customer_retention'

ORDER BY TABLE_TYPE, TABLE_NAME;