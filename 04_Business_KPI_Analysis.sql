/*
Project: Olist E-Commerce Analysis
Author: Amardeep
Purpose: Business KPI Analysis
*/

USE Olist_Ecommerce_DB;
GO

-- 01. Overall Order Performance KPIs

SELECT
    COUNT(*) AS Total_Orders,

    SUM(CASE WHEN order_status = 'delivered'
        THEN 1 ELSE 0 END) AS Delivered_Orders,

    SUM(CASE WHEN order_status = 'canceled'
        THEN 1 ELSE 0 END) AS Canceled_Orders,

    SUM(CASE WHEN order_status = 'shipped'
        THEN 1 ELSE 0 END) AS Shipped_Orders,

    SUM(CASE WHEN order_status = 'unavailable'
        THEN 1 ELSE 0 END) AS Unavailable_Orders,

    SUM(CASE WHEN order_status IN
        ('created', 'approved', 'processing', 'invoiced')
        THEN 1 ELSE 0 END) AS Other_Pending_Orders,

    CAST(
        100.0 * SUM(CASE WHEN order_status = 'delivered'
        THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Delivery_Rate,

    CAST(
        100.0 * SUM(CASE WHEN order_status = 'canceled'
        THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Cancellation_Rate

FROM dbo.vw_clean_orders;



-- 02. Overall Sales Performance KPIs

SELECT
    COUNT(DISTINCT oi.order_id) AS Total_Sales_Orders,

    COUNT(*) AS Total_Items_Sold,

    SUM(oi.price) AS Total_Sales,

    SUM(oi.freight_value) AS Total_Freight,

    SUM(oi.total_item_value) AS Total_Order_Value,

    CAST(
        SUM(oi.price) /
        NULLIF(COUNT(DISTINCT oi.order_id), 0)
        AS DECIMAL(18,2)
    ) AS Average_Order_Value

FROM dbo.vw_clean_order_items AS oi

INNER JOIN dbo.vw_clean_orders AS o
    ON oi.order_id = o.order_id

WHERE o.order_status = 'delivered';



-- 03. Overall Payment Performance KPIs

SELECT
    COUNT(*) AS Total_Payment_Records,

    COUNT(DISTINCT order_id) AS Orders_With_Payment,

    SUM(CAST(payment_value AS DECIMAL(18,2)))
        AS Total_Payment_Value,

    CAST(
        SUM(CAST(payment_value AS DECIMAL(18,2)))
        / NULLIF(COUNT(DISTINCT order_id), 0)
        AS DECIMAL(18,2)
    ) AS Average_Payment_Per_Order

FROM dbo.order_payments;



-- 04. Payment Method Performance

SELECT
    payment_type,

    COUNT(*) AS Total_Transactions,

    COUNT(DISTINCT order_id) AS Total_Orders,

    SUM(CAST(payment_value AS DECIMAL(18,2)))
        AS Total_Payment_Value,

    CAST(
        100.0 * SUM(CAST(payment_value AS DECIMAL(18,2)))
        / NULLIF(
            SUM(SUM(CAST(payment_value AS DECIMAL(18,2))))
            OVER(), 0
        )
        AS DECIMAL(10,2)
    ) AS Payment_Contribution_Pct

FROM dbo.order_payments

GROUP BY payment_type

ORDER BY Total_Payment_Value DESC;



-- 05. Overall Customer KPIs

SELECT
    COUNT(*) AS Total_Customer_Records,

    COUNT(DISTINCT customer_id)
        AS Unique_Customer_IDs,

    COUNT(DISTINCT customer_unique_id)
        AS Total_Unique_Customers,

    COUNT(DISTINCT customer_city)
        AS Total_Cities,

    COUNT(DISTINCT customer_state)
        AS Total_States

FROM dbo.customers;



-- 06. Single-Order vs Repeat Customers

WITH Customer_Orders AS
(
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS Total_Orders

    FROM dbo.customers AS c

    INNER JOIN dbo.orders AS o
        ON c.customer_id = o.customer_id

    GROUP BY c.customer_unique_id
)

SELECT
    COUNT(*) AS Total_Customers,

    SUM(CASE
        WHEN Total_Orders = 1 THEN 1
        ELSE 0
    END) AS Single_Order_Customers,

    SUM(CASE
        WHEN Total_Orders > 1 THEN 1
        ELSE 0
    END) AS Repeat_Customers,

    CAST(
        100.0 * SUM(CASE
            WHEN Total_Orders > 1 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Repeat_Customer_Rate

FROM Customer_Orders;


-- 07. Geographic Sales Performance

SELECT TOP 10
    c.customer_state,

    COUNT(DISTINCT c.customer_unique_id)
        AS Total_Customers,

    COUNT(DISTINCT o.order_id)
        AS Total_Orders,

    SUM(oi.price) AS Total_Sales

FROM dbo.customers AS c

INNER JOIN dbo.orders AS o
    ON c.customer_id = o.customer_id

INNER JOIN dbo.vw_clean_order_items AS oi
    ON o.order_id = oi.order_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_state

ORDER BY Total_Sales DESC;



-- 08. Product Category Performance

SELECT TOP 10
    p.product_category,

    COUNT(DISTINCT p.product_id)
        AS Unique_Products_Sold,

    COUNT(DISTINCT oi.order_id)
        AS Total_Orders,

    COUNT(*) AS Total_Items_Sold,

    SUM(oi.price) AS Total_Sales,

    SUM(oi.freight_value) AS Total_Freight

FROM dbo.vw_clean_order_items AS oi

INNER JOIN dbo.vw_clean_products AS p
    ON oi.product_id = p.product_id

INNER JOIN dbo.orders AS o
    ON oi.order_id = o.order_id

WHERE o.order_status = 'delivered'

GROUP BY p.product_category

ORDER BY Total_Sales DESC;



-- 09. Seller Performance Analysis

SELECT TOP 10
    s.seller_id,
    s.seller_city,
    s.seller_state,

    COUNT(DISTINCT oi.order_id)
        AS Total_Orders,

    COUNT(*) AS Total_Items_Sold,

    SUM(oi.price) AS Total_Sales

FROM dbo.sellers AS s

INNER JOIN dbo.vw_clean_order_items AS oi
    ON s.seller_id = oi.seller_id

INNER JOIN dbo.orders AS o
    ON oi.order_id = o.order_id

WHERE o.order_status = 'delivered'

GROUP BY
    s.seller_id,
    s.seller_city,
    s.seller_state

ORDER BY Total_Sales DESC;



-- 10. Overall Delivery Performance

SELECT
    COUNT(*) AS Delivered_Orders,

    SUM(CASE
        WHEN delivery_performance = 'On Time'
        THEN 1 ELSE 0
    END) AS On_Time_Orders,

    SUM(CASE
        WHEN delivery_performance = 'Late Delivery'
        THEN 1 ELSE 0
    END) AS Late_Orders,

    CAST(
        100.0 * SUM(CASE
            WHEN delivery_performance = 'On Time'
            THEN 1 ELSE 0
        END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS On_Time_Delivery_Rate,

    CAST(
        AVG(CAST(DATEDIFF(
            DAY,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS Avg_Delivery_Days

FROM dbo.vw_clean_orders

WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NOT NULL;



-- 11. Customer Review Performance

SELECT
    COUNT(*) AS Total_Reviews,

    COUNT(DISTINCT order_id)
        AS Total_Reviewed_Orders,

    CAST(
        AVG(CAST(review_score AS DECIMAL(10,2)))
        AS DECIMAL(10,2)
    ) AS Average_Review_Score,

    SUM(CASE
        WHEN review_score >= 4
        THEN 1 ELSE 0
    END) AS Positive_Reviews,

    SUM(CASE
        WHEN review_score = 3
        THEN 1 ELSE 0
    END) AS Neutral_Reviews,

    SUM(CASE
        WHEN review_score <= 2
        THEN 1 ELSE 0
    END) AS Negative_Reviews,

    CAST(
        100.0 * SUM(CASE
            WHEN review_score >= 4
            THEN 1 ELSE 0
        END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS Positive_Review_Rate

FROM dbo.order_reviews;


-- 12. Impact of Delivery Performance on Reviews

WITH Order_Reviews AS
(
    SELECT
        order_id,
        AVG(CAST(review_score AS DECIMAL(10,2)))
            AS Avg_Review_Score
    FROM dbo.order_reviews
    GROUP BY order_id
)

SELECT
    o.delivery_performance,

    COUNT(*) AS Total_Reviewed_Orders,

    CAST(
        AVG(r.Avg_Review_Score)
        AS DECIMAL(10,2)
    ) AS Average_Review_Score

FROM dbo.vw_clean_orders AS o

INNER JOIN Order_Reviews AS r
    ON o.order_id = r.order_id

WHERE o.delivery_performance IN
    ('On Time', 'Late Delivery')

GROUP BY o.delivery_performance

ORDER BY Average_Review_Score DESC;



