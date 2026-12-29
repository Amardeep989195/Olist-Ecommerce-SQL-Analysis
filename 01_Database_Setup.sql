-- Creating Database Olist_Ecommerce--

CREATE DATABASE Olist_Ecommerce_DB;
GO

USE Olist_Ecommerce_DB;
GO

-- Renaming tables for better readability and easier access

EXEC sp_rename 'dbo.olist_customers_dataset', 'customers';

EXEC sp_rename 'dbo.olist_geolocation_dataset', 'geolocation';

EXEC sp_rename 'dbo.olist_order_items_dataset', 'order_items';

EXEC sp_rename 'dbo.olist_order_payments_dataset', 'order_payments';

EXEC sp_rename 'dbo.olist_order_reviews_dataset', 'order_reviews';

EXEC sp_rename 'dbo.olist_orders_dataset', 'orders';

EXEC sp_rename 'dbo.olist_products_dataset', 'products';

EXEC sp_rename 'dbo.olist_sellers_dataset', 'sellers';

EXEC sp_rename 'dbo.product_category_name_translation', 'category_translation';

