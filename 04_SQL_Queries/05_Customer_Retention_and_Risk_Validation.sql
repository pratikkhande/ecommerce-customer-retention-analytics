USE ecommerce_customer_retention;

DESCRIBE vw_tableau_cohorts;

DESCRIBE vw_tableau_cancellations;

SELECT
    Recency_Segment,
    Customer_Risk_Category,
    Inactive_Flag,
    Reactivation_Priority,
    COUNT(*) AS Total_Customers
FROM vw_tableau_customers
GROUP BY
    Recency_Segment,
    Customer_Risk_Category,
    Inactive_Flag,
    Reactivation_Priority
ORDER BY MIN(Recency_Sort_Order);

SELECT
    SUM(Inactive_Flag)
        AS Inactive_Customers,

    ROUND(
        SUM(Inactive_Flag) * 100.0 / COUNT(*), 2
    ) AS Inactive_Customer_Rate,

    ROUND(SUM(Inactive_Historical_Revenue), 2)
        AS Inactive_Historical_Revenue,

    ROUND(AVG(Days_To_Second_Purchase), 2)
        AS Avg_Days_To_Second_Purchase,

    SUM(Cancellation_Flag)
        AS Customers_With_Cancellations

FROM vw_tableau_customers;

-- =====================================================
-- Step 11.4.1: Cohort Retention Data Verification
-- =====================================================

SELECT
    Cohort_Month,
    Activity_Month,
    Cohort_Index,
    Cohort_Index_Label,
    Cohort_Size,
    Active_Customers,
    Retention_Rate,
    Observation_Status,
    Complete_Month_Flag
FROM vw_tableau_cohorts
ORDER BY
    Cohort_Month,
    Cohort_Index
LIMIT 20;

-- =====================================================
-- Step 11.5.1: Time to Second Purchase Analysis
-- =====================================================

SELECT
    Purchase_Interval_Segment,
    Interval_Sort_Order,
    COUNT(DISTINCT CustomerID) AS Total_Customers,
    MIN(Days_To_Second_Purchase) AS Minimum_Days,
    MAX(Days_To_Second_Purchase) AS Maximum_Days,
    ROUND(AVG(Days_To_Second_Purchase), 2) AS Average_Days,
    ROUND(SUM(Total_Revenue), 2) AS Total_Revenue
FROM vw_tableau_customers
GROUP BY
    Purchase_Interval_Segment,
    Interval_Sort_Order
ORDER BY Interval_Sort_Order;

-- =====================================================
-- Step 11.6.1: Customer Reactivation Priority Analysis
-- =====================================================

SELECT
    Reactivation_Priority,
    Reactivation_Sort_Order,
    COUNT(DISTINCT CustomerID) AS Total_Customers,

    ROUND(
        COUNT(DISTINCT CustomerID) * 100.0 /
        SUM(COUNT(DISTINCT CustomerID)) OVER(), 2
    ) AS Customer_Percentage,

    ROUND(SUM(Total_Revenue), 2)
        AS Historical_Revenue,

    ROUND(AVG(Total_Revenue), 2)
        AS Avg_Revenue_Per_Customer,

    ROUND(AVG(Recency_Days), 2)
        AS Avg_Recency_Days,

    ROUND(AVG(Total_Orders), 2)
        AS Avg_Purchase_Frequency

FROM vw_tableau_customers
WHERE Inactive_Flag = 1
GROUP BY
    Reactivation_Priority,
    Reactivation_Sort_Order
ORDER BY Reactivation_Sort_Order;

-- ============================================
-- Chart 4: Monthly Cancellation Value Trend
-- ============================================

SELECT
    Year_Month_Number,
    Month_Year,
    COUNT(DISTINCT InvoiceNo) AS Cancellation_Invoices,
    COUNT(DISTINCT CustomerID) AS Customers_With_Cancellations,
    SUM(Cancelled_Units) AS Total_Cancelled_Units,
    ROUND(SUM(Cancellation_Value), 2) AS Total_Cancellation_Value
FROM vw_tableau_cancellations
WHERE Identified_Customer_Flag = 1
    AND Partial_Month_Flag = 0
GROUP BY
    Year_Month_Number,
    Month_Year
ORDER BY Year_Month_Number;

-- Dashboard 3: Australia Country Filter Validation

USE ecommerce_customer_retention;

SELECT
    COUNT(DISTINCT CustomerID) AS Total_Customers,

    SUM(Inactive_Flag) AS Inactive_Customers,

    ROUND(
        SUM(Inactive_Flag) * 100.0 / COUNT(*),
        2
    ) AS Inactive_Customer_Rate,

    ROUND(
        SUM(Inactive_Historical_Revenue),
        2
    ) AS Inactive_Historical_Revenue,

    ROUND(
        AVG(Days_To_Second_Purchase),
        2
    ) AS Avg_Days_To_Second_Purchase,

    SUM(Cancellation_Flag) AS Customers_With_Cancellations

FROM vw_tableau_customers

WHERE CustomerID IN (
    SELECT DISTINCT CustomerID
    FROM vw_tableau_sales
    WHERE Country = 'Australia'
);