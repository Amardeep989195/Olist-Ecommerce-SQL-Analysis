/*
Project: Olist E-Commerce Analysis
Author: Amardeep
Purpose: Data Cleaning and Transformation
*/

USE Olist_Ecommerce_DB;
GO

-- 01. Create Cleaned Products View

CREATE OR ALTER VIEW dbo.vw_clean_products
AS

SELECT
    p.product_id,

    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Uncategorized'
    ) AS product_category,

    p.product_name_lenght AS product_name_length,
    p.product_description_lenght AS product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm

FROM dbo.products AS p

LEFT JOIN dbo.category_translation AS ct
    ON p.product_category_name = ct.product_category_name;
GO

-- 02. Validate Cleaned View

SELECT
    COUNT(*) AS Total_Products,
    COUNT(*) - COUNT(product_category) AS Null_Categories,
    SUM(CASE
        WHEN product_category = 'Uncategorized'
        THEN 1 ELSE 0
    END) AS Uncategorized_Products
FROM dbo.vw_clean_products;


-- 03. Create Cleaned Order Items View

GO

CREATE OR ALTER VIEW dbo.vw_clean_order_items
AS

SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,

    CAST(price AS DECIMAL(18,2)) AS price,

    CAST(freight_value AS DECIMAL(18,2))
        AS freight_value,

    CAST(price AS DECIMAL(18,2))
    + CAST(freight_value AS DECIMAL(18,2))
        AS total_item_value

FROM dbo.order_items;
GO


-- 04. Validate Cleaned Order Items

SELECT
    COUNT(*) AS Total_Records,
    SUM(price) AS Total_Product_Value,
    SUM(freight_value) AS Total_Freight_Value,
    SUM(total_item_value) AS Total_Item_Value
FROM dbo.vw_clean_order_items;


-- 05. Create Cleaned Payments View

GO

CREATE OR ALTER VIEW dbo.vw_clean_payments
AS

SELECT
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,

    CAST(payment_value AS DECIMAL(18,2))
        AS payment_value

FROM dbo.order_payments;
GO


-- 06. Validate Cleaned Payments

SELECT
    COUNT(*) AS Total_Payment_Records,
    COUNT(DISTINCT order_id) AS Total_Orders,
    SUM(payment_value) AS Total_Payment_Value
FROM dbo.vw_clean_payments;


-- 07. Aggregate Payments at Order Level

GO

CREATE OR ALTER VIEW dbo.vw_order_level_payments
AS

SELECT
    order_id,
    COUNT(*) AS payment_transactions,
    SUM(payment_value) AS total_payment_value

FROM dbo.vw_clean_payments

GROUP BY order_id;
GO


-- 08. Validate Order-Level Payments

SELECT
    COUNT(*) AS Total_Orders,
    SUM(payment_transactions) AS Total_Transactions,
    SUM(total_payment_value) AS Total_Payment_Value
FROM dbo.vw_order_level_payments;


-- 09. Identify Orders Without Payment Records

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp
FROM dbo.orders AS o

LEFT JOIN dbo.vw_order_level_payments AS p
    ON o.order_id = p.order_id

WHERE p.order_id IS NULL;


-- 10. Create Cleaned Orders View

GO

CREATE OR ALTER VIEW dbo.vw_clean_orders
AS

SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,

    CAST(order_purchase_timestamp AS DATE)
        AS order_date,

    DATEDIFF(
        DAY,
        order_purchase_timestamp,
        order_delivered_customer_date
    ) AS delivery_days,

    CASE
        WHEN order_status <> 'delivered'
            THEN 'Not Delivered'

        WHEN order_delivered_customer_date IS NULL
            THEN 'Missing Delivery Date'

        WHEN CAST(order_delivered_customer_date AS DATE)
             <= CAST(order_estimated_delivery_date AS DATE)
            THEN 'On Time'

        ELSE 'Late Delivery'
    END AS delivery_performance,

    CASE
        WHEN order_status = 'delivered'
             AND order_delivered_customer_date IS NULL
            THEN 'Missing Delivery Date'

        WHEN order_status = 'canceled'
             AND order_delivered_customer_date IS NOT NULL
            THEN 'Canceled With Delivery Date'

        ELSE 'No Flag'
    END AS data_quality_flag

FROM dbo.orders;
GO


-- 11. Validate Cleaned Orders

SELECT
    delivery_performance,
    COUNT(*) AS Total_Orders
FROM dbo.vw_clean_orders
GROUP BY delivery_performance
ORDER BY Total_Orders DESC;


SELECT
    data_quality_flag,
    COUNT(*) AS Total_Orders
FROM dbo.vw_clean_orders
GROUP BY data_quality_flag;



-- 12. Create Order-Level Reviews View

GO

CREATE OR ALTER VIEW dbo.vw_order_level_reviews
AS

SELECT
    order_id,

    COUNT(*) AS total_reviews,

    AVG(CAST(review_score AS DECIMAL(10,2)))
        AS avg_review_score,

    MIN(review_score) AS min_review_score,

    MAX(review_score) AS max_review_score

FROM dbo.order_reviews

GROUP BY order_id;
GO


-- 13. Validate Order-Level Reviews

SELECT
    COUNT(*) AS Total_Reviewed_Orders,
    SUM(total_reviews) AS Total_Review_Records,
    CAST(AVG(avg_review_score) AS DECIMAL(10,2))
        AS Avg_Order_Review_Score
FROM dbo.vw_order_level_reviews;


-- 14. Create Cleaned Geolocation View

GO

CREATE OR ALTER VIEW dbo.vw_clean_geolocation
AS

SELECT DISTINCT
    geolocation_zip_code_prefix,
    geolocation_lat,
    geolocation_lng,
    geolocation_city,
    geolocation_state

FROM dbo.geolocation;
GO


-- 15. Validate Cleaned Geolocation

SELECT
    COUNT(*) AS Total_Cleaned_Records,
    COUNT(DISTINCT geolocation_zip_code_prefix)
        AS Unique_Zip_Codes
FROM dbo.vw_clean_geolocation;



