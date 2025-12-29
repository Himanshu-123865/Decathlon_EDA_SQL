/* 

Customer Report: Highlights all the Key metrics & patters related to the customer data.

Highlights:
    1. Gathers essential fields such as names, ages, and transaction details.
	2. Segments customers into categories (VIP, Regular, New) and age groups.
    3. Aggregates customer-level metrics:
	   - total orders
	   - total sales
	   - total quantity purchased
	   - total products
	   - lifespan (in months)
    4. Calculates valuable KPIs:
	    - recency (months since last order)
		- average order value
		- average monthly spend
        
        */
	
    
    -- 1) Base query table for the report 
    WITH Base_query AS(
    SELECT
order_number,
S.product_key,
order_date,
sales_amount,
quantity,
c.customer_key,
customer_number,
CONCAT(first_name, ' ', last_name) AS customer_name,
TIMESTAMPDIFF(year, c.birthdate, NOW()) AS age

FROM gold_fact_sales S
LEFT JOIN gold_dim_customers c
ON c.customer_key = S.customer_key
WHERE order_date IS NOT NULL ) ,

/* 2) Customer level aggregate metrics 
	 - total orders
	 - total sales
	 - total quantity purchased
	 - total products
	 - lifespan (in months)
     
     */
    All_customer_aggregations AS( 
    SELECT
customer_key,
customer_number,
customer_name,
 age,
 MAX(order_date) AS Last_order,
  COUNT(order_number) AS Total_orders,
COUNT( DISTINCT product_key) as Total_products,
TIMESTAMPDIFF(MONTH,MIN(order_date),MAX(Order_date)) AS lifespan,
SUM(sales_amount) as Total_sales ,
SUM(quantity) AS Total_quantity 
FROM Base_query
GROUP BY 
customer_key,
customer_number,
customer_name,
 age

 )
 
 /*    KPI Calculations:
	    - recency (months since last order)
		- average order value
		- average monthly spend
        
        */

 
SELECT customer_key,
customer_number,
customer_name,
 age,
 lifespan,

CASE WHEN lifespan >= 12 AND Total_sales  > 5000 THEN "VIP"
WHEN lifespan >= 12 AND Total_sales <= 5000 THEN "Regular"
ELSE "New" END AS " Customer_categories",
CASE 
	 WHEN age < 20 THEN 'Under 20'
	 WHEN age between 20 and 29 THEN '20-29'
	 WHEN age between 30 and 39 THEN '30-39'
	 WHEN age between 40 and 49 THEN '40-49'
	 ELSE '50 and above'
END AS age_group,
timestampdiff(MONTH, Last_order,NOW()) AS Recency,
 Total_orders,
Total_products,
Total_sales ,
CASE WHEN Total_sales = 0 THEN  0 else
ROUND(Total_sales/total_orders,2) END AS Average_order_value,
CASE WHEN Total_sales = 0 THEN  0 else
ROUND(Total_sales/Lifespan,2) END AS Average_monthly_spend,
Total_quantity 
FROM  All_customer_aggregations

    