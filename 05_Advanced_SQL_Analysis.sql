/*
Project: Olist E-Commerce Analysis
Author: Amardeep
Purpose: Advanced SQL and Sales Trend Analysis
*/

USE Olist_Ecommerce_DB;
GO


-- 01. Monthly Sales Performance

SELECT
    YEAR(o.order_purchase_timestamp) AS Sales_Year,

    MONTH(o.order_purchase_timestamp) AS Sales_Month,

    COUNT(DISTINCT o.order_id) AS Total_Orders,

    COUNT(*) AS Total_Items_Sold,

    SUM(oi.price) AS Total_Sales

FROM dbo.vw_clean_orders AS o

INNER JOIN dbo.vw_clean_order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_status = 'delivered'

GROUP BY
    YEAR(o.order_purchase_timestamp),
    MONTH(o.order_purchase_timestamp)

ORDER BY Sales_Year, Sales_Month;



-- 02. Month-over-Month Sales Growth

WITH Monthly_Sales AS
(
    SELECT
        DATEFROMPARTS(
            YEAR(o.order_purchase_timestamp),
            MONTH(o.order_purchase_timestamp),
            1
        ) AS Sales_Month,

        SUM(oi.price) AS Total_Sales

    FROM dbo.vw_clean_orders AS o

    INNER JOIN dbo.vw_clean_order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        YEAR(o.order_purchase_timestamp),
        MONTH(o.order_purchase_timestamp)
),

Previous_Month AS
(
    SELECT
        Sales_Month,
        Total_Sales,

        LAG(Sales_Month) OVER(
            ORDER BY Sales_Month
        ) AS Previous_Month_Date,

        LAG(Total_Sales) OVER(
            ORDER BY Sales_Month
        ) AS Previous_Month_Sales

    FROM Monthly_Sales
)

SELECT
    Sales_Month,
    Total_Sales,
    Previous_Month_Sales,

    CASE
        WHEN DATEDIFF(
            MONTH, Previous_Month_Date, Sales_Month
        ) = 1
        THEN CAST(
            100.0 * (Total_Sales - Previous_Month_Sales)
            / NULLIF(Previous_Month_Sales, 0)
            AS DECIMAL(10,2)
        )
    END AS MoM_Growth_Pct

FROM Previous_Month

ORDER BY Sales_Month;




-- 03. Cumulative Monthly Sales

WITH Monthly_Sales AS
(
    SELECT
        DATEFROMPARTS(
            YEAR(o.order_purchase_timestamp),
            MONTH(o.order_purchase_timestamp),
            1
        ) AS Sales_Month,

        SUM(oi.price) AS Total_Sales

    FROM dbo.vw_clean_orders AS o

    INNER JOIN dbo.vw_clean_order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        YEAR(o.order_purchase_timestamp),
        MONTH(o.order_purchase_timestamp)
)

SELECT
    Sales_Month,
    Total_Sales,

    SUM(Total_Sales) OVER(
        ORDER BY Sales_Month
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS Cumulative_Sales

FROM Monthly_Sales

ORDER BY Sales_Month;



-- 04. Year-over-Year Sales Growth

WITH Yearly_Sales AS
(
    SELECT
        YEAR(o.order_purchase_timestamp) AS Sales_Year,
        COUNT(DISTINCT o.order_id) AS Total_Orders,
        SUM(oi.price) AS Total_Sales

    FROM dbo.vw_clean_orders AS o

    INNER JOIN dbo.vw_clean_order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'
        AND YEAR(o.order_purchase_timestamp) IN (2017, 2018)
        AND MONTH(o.order_purchase_timestamp) <= 8

    GROUP BY YEAR(o.order_purchase_timestamp)
),

Previous_Year AS
(
    SELECT *,
        LAG(Total_Sales) OVER(
            ORDER BY Sales_Year
        ) AS Previous_Year_Sales

    FROM Yearly_Sales
)

SELECT
    Sales_Year,
    Total_Orders,
    Total_Sales,
    Previous_Year_Sales,

    CAST(
        100.0 * (Total_Sales - Previous_Year_Sales)
        / NULLIF(Previous_Year_Sales, 0)
        AS DECIMAL(10,2)
    ) AS YoY_Growth_Pct

FROM Previous_Year

ORDER BY Sales_Year;


-- 05. Product Category Ranking and Sales Contribution

WITH Category_Sales AS
(
    SELECT
        p.product_category,

        COUNT(DISTINCT o.order_id) AS Total_Orders,

        COUNT(*) AS Total_Items_Sold,

        SUM(oi.price) AS Total_Sales

    FROM dbo.vw_clean_order_items AS oi

    INNER JOIN dbo.vw_clean_orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN dbo.vw_clean_products AS p
        ON oi.product_id = p.product_id

    WHERE o.order_status = 'delivered'

    GROUP BY p.product_category
)

SELECT
    DENSE_RANK() OVER(
        ORDER BY Total_Sales DESC
    ) AS Sales_Rank,

    product_category,
    Total_Orders,
    Total_Items_Sold,
    Total_Sales,

    CAST(
        100.0 * Total_Sales
        / NULLIF(SUM(Total_Sales) OVER(), 0)
        AS DECIMAL(10,2)
    ) AS Sales_Contribution_Pct

FROM Category_Sales

ORDER BY Sales_Rank;



-- 06. Pareto Analysis of Product Categories

WITH Category_Sales AS
(
    SELECT
        p.product_category,
        SUM(oi.price) AS Total_Sales

    FROM dbo.vw_clean_order_items AS oi

    INNER JOIN dbo.vw_clean_orders AS o
        ON oi.order_id = o.order_id

    INNER JOIN dbo.vw_clean_products AS p
        ON oi.product_id = p.product_id

    WHERE o.order_status = 'delivered'

    GROUP BY p.product_category
),

Pareto_Analysis AS
(
    SELECT
        product_category,
        Total_Sales,

        SUM(Total_Sales) OVER() AS Overall_Sales,

        SUM(Total_Sales) OVER(
            ORDER BY Total_Sales DESC, product_category
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS Cumulative_Sales

    FROM Category_Sales
)

SELECT
    product_category,
    Total_Sales,
    Cumulative_Sales,

    CAST(
        100.0 * Cumulative_Sales
        / NULLIF(Overall_Sales, 0)
        AS DECIMAL(10,2)
    ) AS Cumulative_Sales_Pct,

    CASE
        WHEN 100.0 * (Cumulative_Sales - Total_Sales)
             / NULLIF(Overall_Sales, 0) < 80
        THEN 'Core Category'
        ELSE 'Other Category'
    END AS Category_Segment

FROM Pareto_Analysis

ORDER BY Total_Sales DESC, product_category;



-- 07. Customer RFM Metrics

WITH Reference_Date AS
(
    SELECT
        DATEADD(
            DAY, 1,
            CAST(MAX(order_purchase_timestamp) AS DATE)
        ) AS Analysis_Date

    FROM dbo.vw_clean_orders
    WHERE order_status = 'delivered'
),

Customer_RFM AS
(
    SELECT
        c.customer_unique_id,

        MAX(o.order_purchase_timestamp)
            AS Last_Purchase_Date,

        DATEDIFF(
            DAY,
            MAX(o.order_purchase_timestamp),
            r.Analysis_Date
        ) AS Recency,

        COUNT(DISTINCT o.order_id)
            AS Frequency,

        SUM(oi.price)
            AS Monetary

    FROM dbo.vw_clean_orders AS o

    INNER JOIN dbo.customers AS c
        ON o.customer_id = c.customer_id

    INNER JOIN dbo.vw_clean_order_items AS oi
        ON o.order_id = oi.order_id

    CROSS JOIN Reference_Date AS r

    WHERE o.order_status = 'delivered'

    GROUP BY
        c.customer_unique_id,
        r.Analysis_Date
)

SELECT TOP 20 *
FROM Customer_RFM
ORDER BY Monetary DESC;



-- 08. RFM Customer Segmentation

WITH Reference_Date AS
(
    SELECT
        DATEADD(
            DAY, 1,
            CAST(MAX(order_purchase_timestamp) AS DATE)
        ) AS Analysis_Date

    FROM dbo.vw_clean_orders
    WHERE order_status = 'delivered'
),

Customer_RFM AS
(
    SELECT
        c.customer_unique_id,

        DATEDIFF(
            DAY,
            MAX(o.order_purchase_timestamp),
            r.Analysis_Date
        ) AS Recency,

        COUNT(DISTINCT o.order_id) AS Frequency,

        SUM(oi.price) AS Monetary

    FROM dbo.vw_clean_orders AS o

    INNER JOIN dbo.customers AS c
        ON o.customer_id = c.customer_id

    INNER JOIN dbo.vw_clean_order_items AS oi
        ON o.order_id = oi.order_id

    CROSS JOIN Reference_Date AS r

    WHERE o.order_status = 'delivered'

    GROUP BY
        c.customer_unique_id,
        r.Analysis_Date
),

Customer_Segments AS
(
    SELECT *,
        CASE
            WHEN Recency <= 90
                AND Frequency >= 2
                AND Monetary >= 500
                THEN 'Champions'

            WHEN Recency <= 180
                AND Frequency >= 2
                THEN 'Loyal Customers'

            WHEN Recency > 180
                AND Frequency >= 2
                THEN 'At Risk'

            WHEN Monetary >= 500
                THEN 'High Value Customers'

            WHEN Recency <= 90
                THEN 'Recent Customers'

            WHEN Recency <= 180
                THEN 'Potential Customers'

            ELSE 'Inactive Customers'

        END AS Customer_Segment

    FROM Customer_RFM
)

SELECT
    Customer_Segment,

    COUNT(*) AS Total_Customers,

    SUM(Frequency) AS Total_Orders,

    SUM(Monetary) AS Total_Sales,

    CAST(
        AVG(CAST(Recency AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS Avg_Recency_Days,

    CAST(
        AVG(Monetary) AS DECIMAL(18,2)
    ) AS Avg_Customer_Spending,

    CAST(
        100.0 * SUM(Monetary)
        / NULLIF(SUM(SUM(Monetary)) OVER(), 0)
        AS DECIMAL(10,2)
    ) AS Sales_Contribution_Pct

FROM Customer_Segments

GROUP BY Customer_Segment

ORDER BY Total_Sales DESC;