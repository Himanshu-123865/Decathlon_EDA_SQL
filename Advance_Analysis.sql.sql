USE datawarhousinganalytics ;

/* Finding sales trend over the time to 
A) Track sales pattern to gain insights on growth/decline of sales YoY
B) Find the sesaonality of the sales & track overs & unders.
 */
 
 -- A) Sales pattern & % growth/decline in sales YoY.
 SELECT Year,sales,
 LAG(sales) OVER(order by year) AS prev_year_sales,
 Concat(ROUND(((sales -LAG(sales) OVER(order by year)) /LAG(sales) OVER(order by year) )* 100,2)," ",'%') AS '%_change'
 FROM  (

SELECT Year(Order_date) AS Year , SUM(Sales_amount) AS Sales 
FROM  gold_fact_sales
WHERE Year(order_date) IS NOT NULL
GROUP BY  Year(Order_date)
ORDER BY YEAR(order_date)) T
 ;
 
-- B)  Month on Month Sales pattern & growth/decline to analyze seasonal patterns
SELECT Month,sales,
 LAG(sales) OVER(order by month_no) AS prev_Month_sales,
 Concat(ROUND(((sales -LAG(sales) OVER(order by month_no)) /LAG(sales) OVER(order by month_no) )* 100,2)," ",'%') AS '%_change'
 FROM(

SELECT date_format(order_date,'%b') as Month,MONTH(order_date) as Month_no, SUM(Sales_amount) As Sales
FROM  gold_fact_sales
GROUP BY date_format(order_date,'%b'),Month(order_date)
Order by month_no

) t
WHERE MONTH IS NOT NULL
order by Month_no ;

/* 2) Finding the product performance  
A)  Understand the products with sales above & below average 
B) Find the Top 5 products with Highest sales in each category to understand top performing products 
*/

-- A)  Understand the products with sales above & below average 

WITH CTE_1 AS (
SELECT  YEAR(Order_date) AS Year,p.product_name,SUM(sales_amount) AS sales 
FROM gold_fact_sales S
LEFT JOIN gold_dim_products p
ON s.product_key = p.product_key 
WHERE YEAR(Order_date) IS NOT NULL 
GROUP BY p.product_name,YEAR(Order_date)
ORDER BY product_name,YEAR(Order_date)
 )
 
 SELECT *,
 AVG(sales) OVER(PARTITION BY product_name) AS AVg_sales,
 sales -  AVG(sales) OVER(PARTITION BY product_name) AS AVg_sales_diff,
 CASE WHEN ( sales -  AVG(sales) OVER(PARTITION BY product_name) ) > 0 THEN "Above average"
 WHEN ( sales -  AVG(sales) OVER(PARTITION BY product_name) ) < 0 THEN "Below average"
 ELSE "No change" END AS "Avg_change" ,
 LAG(sales) OVER(PARTITION BY product_name ORDER BY Year ASC) AS Prev_year_sales,
 Sales -   LAG(sales) OVER(PARTITION BY product_name ORDER BY Year ASC) AS Curr_vs_Prev_sales,
 CASE WHEN Sales -   LAG(sales) OVER(PARTITION BY product_name ORDER BY Year ASC) > 0 THEN "Increase"
 WHEN Sales -   LAG(sales) OVER(PARTITION BY product_name ORDER BY Year ASC) < 0  THEN "Decrease"
 ELSE " No change" END Prev_year_change
FROM CTE_1 
order by product_name, year;


-- B) Find the Top 5 products with Highest sales in each category
WITH Cte_1 AS(
SELECT  category,p.product_name,SUM(sales_amount) AS sales 
FROM gold_fact_sales S
LEFT JOIN gold_dim_products p
ON s.product_key = p.product_key 
GROUP BY category,p.product_name),
CTE_2 AS (
SELECT *,
DENSE_RANK() OVER(PARTITION BY category ORDER BY sales DESC) AS Rank_by_sales 
FROM CTE_1 
)
SELECT * FROM CTE_2 
WHERE Rank_by_sales <= 5 ;


/* 3) Deduce the whole part analysis to identify Sales contribution from  various categories 
 A) Identify the contribution in sales by different categories 
 B) Share the contibution of sales by gender & marital_status to identify purchase pattern by demography 

*/

SELECT *,
concat(ROUND((Sales / SUM(sales) OVER( ))*100,2),'%')  as Per_total_sales
FROM(
SELECT category, Sum(sales_amount) AS Sales
FROM gold_dim_products P
JOIN gold_fact_sales S
 ON S.product_key = P.product_key 
GROUP BY category
Order by sales desc
 ) t ;
 
 -- B) Contribution of sales by gender & marital_status
 
 SELECT *, 
CONCAT((ROUND(sales/ SUM(sales) OVER(PARTITION BY marital_status),2) )*100,"%") AS percent_of_sales 
FROM 
 
(
 SELECT gender,
 marital_status,
SUM(sales_amount) AS Sales
 FROM gold_fact_sales S
 JOIN gold_dim_customers C
 ON S.customer_key = C.customer_key 
 WHERE gender != "N/A"
 GROUP BY gender, marital_status 
 
 
 ORDER BY  gender ,marital_status  DESC ) T 
 ORDER BY  gender ,marital_status  DESC ;


 /* 4) Data segmentation to identify the different aspect of business like 
    A)  Product segments by cost ranges to understand the product costing 
    B) Group customers by sales to drive the reward programs for customer retention 
    
*/

--  A)  Product segments by cost ranges

SELECT 
CASE WHEN COST BETWEEN 0 AND 500 THEN "0-500" 
WHEN COST BETWEEN 501 AND 1000 THEN "501-1000"
WHEN COST BETWEEN 1001 AND 1500 THEN "1001-1500"
WHEN COST BETWEEN 1501 AND 2000 THEN "1501-2000"
ELSE "2000+" END AS Cost_categories ,
COUNT( DISTINCT product_key) AS No_of_products 
FROM gold_dim_products
GROUP BY cost_categories
ORDER BY cost_categories ;

-- B) Grouping customers by sales in to segments i.e a) VIP : 12 months history & 5000 + sales b) Regular : 12 months history
--  & < 5000 sales  c) New : less than < 12 months in system 

WITH CTE_1 AS(
SELECT customer_key,order_history,sales, 
CASE WHEN order_history >= 365 AND sales  > 5000 THEN "VIP"
WHEN order_history >= 365 AND Sales <= 5000 THEN "Regular"
ELSE "New" END AS " Customer_categories"
FROM(

SELECT customer_key, MIN(order_date),MAX(order_date),
DATEDIFF(MAX(order_date),MIN(order_date)) AS order_history ,
SUM(sales_amount) AS Sales
FROM Gold_fact_sales 
GROUP BY customer_key ) t 

)
SELECT first_name,last_name,order_history, sales, customer_categories 
FROM CTE_1 
JOIN gold_dim_customers C
ON Cte_1.customer_key = C.customer_key ;

-- Total number customers in each category 

WITH CTE_1 AS(
SELECT customer_key,order_history,sales, 
CASE WHEN order_history >= 12 AND sales  > 5000 THEN "VIP"
WHEN order_history >= 12 AND Sales <= 5000 THEN "Regular"
ELSE "New" END AS " Customer_categories"
FROM(

SELECT customer_key, MIN(order_date),MAX(order_date),
TIMESTAMPDIFF(MONTH,MIN(order_date),MAX(order_date)) AS order_history  ,
SUM(sales_amount) AS Sales
FROM Gold_fact_sales 
GROUP BY customer_key ) t 

)
SELECT customer_categories, COUNT( DISTINCT Customer_key) AS Total_customers 
FROM CTE_1
GROUP BY customer_categories 
ORDER by Total_customers DESC ;


SELECT customer_key, MIN(order_date),MAX(order_date),
TIMESTAMPDIFF(MONTH,MIN(order_date),MAX(order_date)) AS order_history ,
SUM(sales_amount) AS Sales
FROM Gold_fact_sales 
GROUP BY customer_key ;



