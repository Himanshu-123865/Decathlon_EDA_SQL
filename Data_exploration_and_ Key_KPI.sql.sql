
USE datawarhousinganalytics ;

/* 1) 	Database Exploration
Purpose:
    - To explore the structure of the database, including the list of tables and their schemas.
    - To inspect the columns and metadata for specific tables.
*/
    
    
    -- A)  Retrieve a list of all tables in the database
SELECT 
    TABLE_CATALOG, 
    TABLE_SCHEMA, 
    TABLE_NAME, 
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES;


-- B)  Retrieve all columns for a specific table (dim_customers)
SELECT 
    COLUMN_NAME, 
    DATA_TYPE, 
    IS_NULLABLE, 
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'dim_customers';

/*

2) Dimensions Exploration

Purpose:
    - To explore the structure of dimension tables.
*/

-- A)  Retrieve a list of unique countries from which customers originate
SELECT DISTINCT 
    country 
FROM gold_dim_customers
ORDER BY country;

-- B)  Retrieve a list of unique categories, subcategories, and products
SELECT DISTINCT 
    category, 
    subcategory, 
    product_name 
FROM gold_dim_products
ORDER BY category, subcategory, product_name;

/*  3) Date Range Exploration 
Purpose:
    - To determine the temporal boundaries of key data points.
    - To understand the range of historical data.
    */
    
    	-- A) Determine the first and last order date and the total duration in months
	SELECT 
		MIN(order_date) AS first_order_date,
		MAX(order_date) AS last_order_date,
		TIMESTAMPDIFF(MONTH, MIN(order_date), MAX(order_date)) AS order_range_months
	FROM gold_fact_sales
    Where order_date >1 ;

	-- B)  Find the youngest and oldest customer based on birthdate
	SELECT
		MIN(birthdate) AS oldest_birthdate,
		TIMESTAMPDIFF(YEAR, MIN(birthdate),NOW()) AS oldest_age,
		MAX(birthdate) AS youngest_birthdate,
		TIMESTAMPDIFF(YEAR, MAX(birthdate), NOW()) AS youngest_age
	FROM gold_dim_customers
    Where birthdate >1;
    
    /* 4) Exploring Measures 
A ) Find the Total Sales
B) Find how many items are sold
C) Find the average selling price
D) Find the Total number of Orders
E) Find the total number of products
F) Find the total number of customers
G) Find the total number of customers that has placed an order
H) Generate a Report that shows all key metrics of the business */

--  Generating solution for all the above questions as a report for easy tracking

SELECT 'Total Sales' AS measure_name,  ROUND(SUM(sales_amount),2) AS measure_value FROM gold_fact_sales
UNION ALL
SELECT 'Total Quantity',  ROUND(SUM(quantity),2) FROM gold_fact_sales
UNION ALL
SELECT 'Average Price',  ROUND(AVG(price),2) FROM gold_fact_sales
UNION ALL
SELECT 'Total Orders',  ROUND(COUNT(DISTINCT order_number),2) FROM gold_fact_sales
UNION ALL
SELECT 'Total Products',  ROUND(COUNT(DISTINCT product_name),2) FROM gold_dim_products
UNION ALL
SELECT 'Total Customers',  ROUND(COUNT(customer_key),2) FROM gold_dim_customers;


