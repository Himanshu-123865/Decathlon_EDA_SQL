
USE datawarhousinganalytics ;

/* Highlights:
    1. Gathers essential fields such as product name, category, subcategory, and cost.
    2. Segments products by revenue to identify High-Performers, Mid-Range, or Low-Performers.
    3. Aggregates product-level metrics:
       - total orders
       - total sales
       - total quantity sold
       - total customers (unique)
       - lifespan (in months)
    4. Calculate valuable KPIs:
       - recency (months since last sale)
       - average order revenue (AOR)
       - average monthly revenue */
       

SELECT * FROM gold_dim_products ;

SELECT * from gold_fact_sales ;

-- 1) Creating the Base query with relevant columns for the report. 

WITH base_query as (
SELECT 
P.product_key,
Product_name,
category,
subcategory,
cost,
Sales_amount - cost AS revenue ,
order_number,
customer_key,
order_date,
shipping_date,
sales_amount,
quantity,
price,
TIMESTAMPDIFF(MONTH,start_date,NOW()) AS Lifespan
FROM Gold_dim_products P
JOIN Gold_fact_sales S
ON P.product_key = S.product_key ),

/* 2) Creating aggregated fields for key mertics
       - total orders
       - total sales
       - total quantity sold
       - total customers (unique)
       - lifespan (in months)
     */

Aggregated_fields AS(
SELECT 
product_key,
Product_name,
category,
subcategory,
AVG(cost) as cost ,
SUM(revenue) As revenue,
COUNT(order_number) AS Total_orders,
COUNT(DISTINCT customer_key) AS Total_customers,
SUM(sales_amount) AS Total_sales,
SUM(quantity) AS Total_quantity,
MAX(Order_date) AS LAST_order_date,
lifespan
FROM 
Base_query 
GROUP BY category,subcategory,product_key,Product_name,lifespan) 

/* 3) Calculating valueable KPI's 
     - recency (months since last sale)
	 - average order revenue (AOR)
	 - average monthly revenue */


SELECT *,
CASE WHEN revenue BETWEEN 0 AND 100000 THEN "Low_performer"
WHEN revenue BETWEEN 100001 AND 500000 THEN "Mid_performer"
ELSE "High_performer" END AS revenue_categories,
TIMESTAMPDIFF(MONTH,Last_order_date,NOW()) AS Recency ,
ROUND(Revenue/Total_orders,2) as Average_order_revenue,
ROUND(Revenue/lifespan,2) AS Average_monthly_revenue 
FROM Aggregated_fields ;




