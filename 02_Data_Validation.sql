/*
Project: Olist E-Commerce Analysis
Author: Amardeep
Purpose: Data Profiling and Validation
*/

USE Olist_Ecommerce_DB;
GO

-- 01. Check All Available Tables

SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;


-- 02. Validate Row Counts Across All Tables

SELECT 'category_translation' AS Table_Name,
       COUNT(*) AS Total_Records
FROM dbo.category_translation

UNION ALL

SELECT 'customers', COUNT(*)
FROM dbo.customers

UNION ALL

SELECT 'geolocation', COUNT(*)
FROM dbo.geolocation

UNION ALL

SELECT 'order_items', COUNT(*)
FROM dbo.order_items

UNION ALL

SELECT 'order_payments', COUNT(*)
FROM dbo.order_payments

UNION ALL

SELECT 'order_reviews', COUNT(*)
FROM dbo.order_reviews

UNION ALL

SELECT 'orders', COUNT(*)
FROM dbo.orders

UNION ALL

SELECT 'products', COUNT(*)
FROM dbo.products

UNION ALL

SELECT 'sellers', COUNT(*)
FROM dbo.sellers

ORDER BY Table_Name;


-- 03. Validate Column Names and Data Types

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- 04. Check NULL Values in Customers Table

SELECT
    COUNT(*) AS Total_Records,

    COUNT(*) - COUNT(customer_id)
        AS Null_Customer_ID,

    COUNT(*) - COUNT(customer_unique_id)
        AS Null_Unique_ID,

    COUNT(*) - COUNT(customer_zip_code_prefix)
        AS Null_Zip_Code,

    COUNT(*) - COUNT(customer_city)
        AS Null_City,

    COUNT(*) - COUNT(customer_state)
        AS Null_State

FROM dbo.customers;

-- 05. Check NULL Values in Orders Table

SELECT
    COUNT(*) AS Total_Records,

    COUNT(*) - COUNT(Order_id)
        AS Null_Order_ID,

    COUNT(*) - COUNT(customer_id)
        AS Null_Customer_ID,

    COUNT(*) - COUNT(order_status)
        AS Null_Orders_status,

    COUNT(*) - COUNT(order_purchase_timestamp)
        AS Null_Order_Purchase_Timestamp,

    COUNT(*) - COUNT(order_approved_at)
        AS Null_orders_approved_at,

    COUNT(*) - COUNT(order_delivered_carrier_date)
        AS Null_order_delivered_carrier_date,

    COUNT(*) - COUNT(order_delivered_customer_date)
        AS Null_order_delivered_customer_date,

    COUNT(*) - COUNT(order_estimated_delivery_date)
        AS Null_order_estimated_delivery_date

FROM dbo.orders;


-- 06. Investigate Missing Dates by Order Status

SELECT
    order_status,

    COUNT(*) AS Total_Orders,

    COUNT(*) - COUNT(order_approved_at)
        AS Missing_Approval,

    COUNT(*) - COUNT(order_delivered_carrier_date)
        AS Missing_Carrier_Date,

    COUNT(*) - COUNT(order_delivered_customer_date)
        AS Missing_Delivery_Date

FROM dbo.orders

GROUP BY order_status

ORDER BY Total_Orders DESC;


/*
Data Quality Findings:

1. Out of 99,441 orders, 2,965 records have
   missing customer delivery dates.

2. Among 96,478 delivered orders:
   - 14 have missing approval dates.
   - 2 have missing carrier dates.
   - 8 have missing customer delivery dates.

3. Six canceled orders contain customer
   delivery dates and require further investigation.

4. Most missing delivery dates are associated
   with non-delivered order statuses.

Recommendation:
Retain the original records and investigate
inconsistent order statuses and timestamps.
Exclude missing delivery dates from delivery
duration calculations where required.
*/
-----------------------------------------------------------------------------

-- 07. Identify Delivered Orders with Missing Delivery Dates

SELECT *
FROM dbo.orders
WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NULL;

-- 08. Identify Canceled Orders with Actual Delivery Dates

SELECT *
FROM dbo.orders
WHERE order_status = 'canceled'
    AND order_delivered_customer_date IS NOT NULL;


-- 09. Automated NULL Validation Across All Tables
-- advanced SQL technique

DECLARE @SQL NVARCHAR(MAX);

SELECT @SQL =
    STRING_AGG(
        CAST(
            'SELECT '''
            + t.name + ''' AS Table_Name, '''
            + c.name + ''' AS Column_Name,
            COUNT(*) AS Total_Records,
            COUNT(*) - COUNT(' + QUOTENAME(c.name) + ')
            AS Null_Count
            FROM dbo.' + QUOTENAME(t.name)
        AS NVARCHAR(MAX)),
        ' UNION ALL '
    )
FROM sys.tables AS t
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE t.schema_id = SCHEMA_ID('dbo')
    AND t.is_ms_shipped = 0;

SET @SQL = @SQL +
    ' ORDER BY Null_Count DESC, Table_Name, Column_Name;';

EXEC sys.sp_executesql @SQL;

-- 10. Investigate Products with Missing Information

SELECT
    COUNT(*) AS Total_Products_With_Missing_Info
FROM dbo.products
WHERE product_category_name IS NULL
    AND product_description_lenght IS NULL
    AND product_name_lenght IS NULL
    AND product_photos_qty IS NULL;

-- 11. Identify Products with Missing Physical Attributes

SELECT
    COUNT(*) AS Total_Products_With_Missing_Dimensions
FROM dbo.products
WHERE product_height_cm IS NULL
    AND product_length_cm IS NULL
    AND product_weight_g IS NULL
    AND product_width_cm IS NULL;



-- 12. Financial Impact of Missing Product Categories

SELECT
    COUNT(DISTINCT p.product_id) AS Total_Products_Sold,
    COUNT(DISTINCT oi.order_id) AS Total_Orders,
    COUNT(*) AS Total_Items_Sold,
    SUM(CAST(oi.price AS DECIMAL(18,2))) AS Total_Sales

FROM dbo.products AS p

INNER JOIN dbo.order_items AS oi
    ON p.product_id = oi.product_id

INNER JOIN dbo.orders AS o
    ON oi.order_id = o.order_id

WHERE p.product_category_name IS NULL
    AND o.order_status = 'delivered';


-- 13. Sales Contribution of Missing Product Categories

SELECT
    SUM(CAST(oi.price AS DECIMAL(18,2)))
        AS Total_Delivered_Sales,

    SUM(CASE
        WHEN p.product_category_name IS NULL
        THEN CAST(oi.price AS DECIMAL(18,2))
        ELSE 0
    END) AS Uncategorized_Sales,

    ROUND(
        100.0 * SUM(CASE
            WHEN p.product_category_name IS NULL
            THEN CAST(oi.price AS DECIMAL(18,2))
            ELSE 0
        END)
        / NULLIF(SUM(CAST(oi.price AS DECIMAL(18,2))), 0),
        2
    ) AS Uncategorized_Sales_Percentage

FROM dbo.order_items AS oi

INNER JOIN dbo.orders AS o
    ON oi.order_id = o.order_id

INNER JOIN dbo.products AS p
    ON oi.product_id = p.product_id

WHERE o.order_status = 'delivered';


/*
Data Quality Finding:

610 products have missing category information.
Among these, 584 distinct products were sold
across 1,392 delivered orders.

These products generated R$ 170,726.63 in sales,
representing 1.29% of delivered product sales.

Recommendation:
Retain these records and classify missing
product categories as 'Uncategorized' in
analytical reporting to prevent sales
underreporting.
*/


-- 14.1 Validate Single Column Unique Keys

SELECT
    'customers' AS Table_Name,
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT customer_id) AS Unique_Records,
    COUNT(*) - COUNT(DISTINCT customer_id) AS Duplicate_Records
FROM dbo.customers

UNION ALL

SELECT 'orders',
    COUNT(*),
    COUNT(DISTINCT order_id),
    COUNT(*) - COUNT(DISTINCT order_id)
FROM dbo.orders

UNION ALL

SELECT 'products',
    COUNT(*),
    COUNT(DISTINCT product_id),
    COUNT(*) - COUNT(DISTINCT product_id)
FROM dbo.products

UNION ALL

SELECT 'sellers',
    COUNT(*),
    COUNT(DISTINCT seller_id),
    COUNT(*) - COUNT(DISTINCT seller_id)
FROM dbo.sellers

UNION ALL

SELECT 'category_translation',
    COUNT(*),
    COUNT(DISTINCT product_category_name),
    COUNT(*) - COUNT(DISTINCT product_category_name)
FROM dbo.category_translation;

-- 14.2 – Composite Key Validation
-- Check Duplicate Order Items

SELECT
    order_id,
    order_item_id,
    COUNT(*) AS Total_Records
FROM dbo.order_items
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;


-- Check Duplicate Order Payments

SELECT
    order_id,
    payment_sequential,
    COUNT(*) AS Total_Records
FROM dbo.order_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;


-- 14.3 Validate Review ID and Order ID Uniqueness

SELECT
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT review_id) AS Unique_Review_ID,
    COUNT(DISTINCT order_id) AS Unique_Order_ID,

    COUNT(*) - COUNT(DISTINCT review_id)
        AS Repeated_Review_ID,

    COUNT(*) - COUNT(DISTINCT order_id)
        AS Repeated_Order_ID

FROM dbo.order_reviews;

-- Check Review ID and Order ID Combination

SELECT
    review_id,
    order_id,
    COUNT(*) AS Total_Records
FROM dbo.order_reviews
GROUP BY review_id, order_id
HAVING COUNT(*) > 1;


-- 14.4 Identify Exact Duplicate Geolocation Records

SELECT
    COUNT(*) AS Total_Records,

    (
        SELECT COUNT(*)
        FROM (
            SELECT DISTINCT *
            FROM dbo.geolocation
        ) AS g
    ) AS Unique_Records,

    COUNT(*) - (
        SELECT COUNT(*)
        FROM (
            SELECT DISTINCT *
            FROM dbo.geolocation
        ) AS g
    ) AS Duplicate_Records

FROM dbo.geolocation;


/*
Duplicate Validation Findings:

1. Seven tables passed their expected unique
   key validation.

2. Order reviews contain repeated review IDs
   and order IDs, but their composite key
   (review_id, order_id) is unique.

3. Geolocation contains 261,831 extra duplicate
   records, representing 26.18% of total records.

Recommendation:
Preserve raw data and remove exact geolocation
duplicates in the analytical layer.
*/


-- 15. Foreign Key and Referential Integrity Validation

SELECT
    'Orders - Customers' AS Relationship,
    COUNT(*) AS Unmatched_Records
FROM dbo.orders AS o
LEFT JOIN dbo.customers AS c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT 'Order Items - Orders', COUNT(*)
FROM dbo.order_items AS oi
LEFT JOIN dbo.orders AS o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT 'Order Items - Products', COUNT(*)
FROM dbo.order_items AS oi
LEFT JOIN dbo.products AS p
    ON oi.product_id = p.product_id
WHERE p.product_id IS NULL

UNION ALL

SELECT 'Order Items - Sellers', COUNT(*)
FROM dbo.order_items AS oi
LEFT JOIN dbo.sellers AS s
    ON oi.seller_id = s.seller_id
WHERE s.seller_id IS NULL

UNION ALL

SELECT 'Order Payments - Orders', COUNT(*)
FROM dbo.order_payments AS op
LEFT JOIN dbo.orders AS o
    ON op.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT 'Order Reviews - Orders', COUNT(*)
FROM dbo.order_reviews AS r
LEFT JOIN dbo.orders AS o
    ON r.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT 'Products - Category Translation', COUNT(*)
FROM dbo.products AS p
LEFT JOIN dbo.category_translation AS ct
    ON p.product_category_name = ct.product_category_name
WHERE ct.product_category_name IS NULL
    AND p.product_category_name IS NOT NULL;


-- 16. Identify Missing Category Translations

SELECT
    p.product_category_name,
    COUNT(*) AS Total_Products
FROM dbo.products AS p

LEFT JOIN dbo.category_translation AS ct
    ON p.product_category_name = ct.product_category_name

WHERE ct.product_category_name IS NULL
    AND p.product_category_name IS NOT NULL

GROUP BY p.product_category_name

ORDER BY Total_Products DESC;


/*
Referential Integrity Findings:

1. All six core transactional relationships
   have zero orphan records.

2. Thirteen products have non-null categories
   without matching English translations.

Recommendation:
Preserve all product records and retain original
category names where translations are unavailable.
*/

