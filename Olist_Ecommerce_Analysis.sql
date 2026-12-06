-- PART 1 — Prepare your MySQL project --
USE olist_ecommerce; 

-- to display all tables --
SHOW TABLES;

-- Step 3. Understand the structure of every table --
DESCRIBE olist_customers_dataset;
DESCRIBE olist_orders_dataset;
DESCRIBE olist_order_items_dataset;
DESCRIBE olist_products_dataset;
DESCRIBE olist_sellers_dataset;
DESCRIBE olist_order_payments_dataset;
DESCRIBE olist_order_reviews_dataset;
DESCRIBE olist_geolocation_dataset;
DESCRIBE product_category_name_translation;

-- PART 2 — Database profiling and data quality --
-- Step 4. Check the total records --
SELECT COUNT(*) FROM olist_customers_dataset;
SELECT COUNT(*) FROM olist_geolocation_dataset;
SELECT COUNT(*) FROM olist_order_items_dataset;
SELECT COUNT(*) FROM olist_order_payments_dataset;
SELECT COUNT(*) FROM olist_order_reviews_dataset;
SELECT COUNT(*) FROM olist_orders_dataset;
SELECT COUNT(*) FROM olist_products_dataset;
SELECT COUNT(*) FROM olist_sellers_dataset;
SELECT COUNT(*) FROM product_category_name_translation;

-- Step 5. Check duplicate records --
-- for customer table --
SELECT
    customer_id,
    COUNT(*) AS total
FROM olist_customers_dataset
GROUP BY customer_id
HAVING COUNT(*) > 1; 

-- for orders --
SELECT
    order_id,
    COUNT(*) AS total
FROM olist_orders_dataset
GROUP BY order_id
HAVING COUNT(*) > 1;

-- for products --
SELECT
    product_id,
    COUNT(*) AS total
FROM olist_products_dataset
GROUP BY product_id
HAVING COUNT(*) > 1;

-- Step 6. Check missing values --
SELECT
    COUNT(*) AS total_records,
    SUM(customer_city IS NULL)
    AS missing_city,
    SUM(customer_state IS NULL)
    AS missing_state
FROM olist_customers_dataset;


SELECT
    SUM(order_purchase_timestamp IS NULL)
    AS missing_purchase_date,
    SUM(order_delivered_customer_date IS NULL)
    AS missing_delivery_date
    FROM olist_orders_dataset;
    
   -- Step 7. Understand order status --
    SELECT
    order_status,
    COUNT(*) AS total_orders
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY total_orders DESC;

-- Step 8. Check date ranges --
SELECT
    MIN(order_purchase_timestamp) AS first_order,
    MAX(order_purchase_timestamp) AS last_order
FROM olist_orders_dataset;

-- Step 9. Check invalid business values --
-- For product prices: -- 
SELECT *
FROM olist_order_items_dataset
WHERE price < 0
   OR freight_value < 0;
   
   -- For payment values: --
   SELECT *
FROM olist_order_payments_dataset
WHERE payment_value < 0;

-- For review scores: --
SELECT *
FROM olist_order_reviews_dataset
WHERE review_score NOT BETWEEN 1 AND 5;

-- PART 3 — Understand database relationships --
-- Step 10. Understand primary keys and foreign keys --

-- Step 11. Understand JOIN --
SELECT
    o.order_id,
    c.customer_city,
    c.customer_state
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
ON o.customer_id = c.customer_id
LIMIT 20;

-- Step 12. Practise different JOIN types --
-- Step 13. Calculate total product revenue --
SELECT
    ROUND(SUM(price), 2) AS total_revenue
FROM olist_order_items_dataset;

-- Step 14. Calculate total orders --
SELECT
    COUNT(DISTINCT order_id) AS total_orders
FROM olist_orders_dataset;

-- Step 15. Calculate average order value --
SELECT
    ROUND(
        SUM(price) / COUNT(DISTINCT order_id),
        2
    ) AS average_order_value
FROM olist_order_items_dataset;

-- Step 16. Calculate monthly revenue --
SELECT
    DATE_FORMAT(
        o.order_purchase_timestamp,
        '%Y-%m'
    ) AS order_month,
    ROUND(SUM(oi.price), 2) AS monthly_revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
ON o.order_id = oi.order_id
GROUP BY order_month
ORDER BY order_month;

-- Step 17. Find the highest-revenue month --
SELECT
    DATE_FORMAT(
        o.order_purchase_timestamp,
        '%Y-%m'
    ) AS order_month,
    ROUND(SUM(oi.price), 2) AS revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
ON o.order_id = oi.order_id
GROUP BY order_month
ORDER BY revenue DESC
LIMIT 1;

-- Step 18. Calculate revenue by order status --
SELECT
    o.order_status,
    ROUND(SUM(oi.price), 2) AS revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
ON o.order_id = oi.order_id
GROUP BY o.order_status
ORDER BY revenue DESC;

-- Step 19. Calculate monthly revenue growth --
WITH monthly_sales AS
(
    SELECT
        DATE_FORMAT(
            o.order_purchase_timestamp,
            '%Y-%m'
        ) AS month,
        SUM(oi.price) AS revenue
        FROM olist_orders_dataset o
        JOIN olist_order_items_dataset oi
    ON o.order_id = oi.order_id
    GROUP BY month
),
sales_comparison AS
(
    SELECT
        month,
        revenue,
        LAG(revenue) OVER (
            ORDER BY month
        ) AS previous_revenue

    FROM monthly_sales
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(
        (revenue - previous_revenue)
        / NULLIF(previous_revenue, 0) * 100,
        2
    ) AS growth_percentage
FROM sales_comparison;

-- PART 5 — Customer behaviour analysis --
-- Step 20. Find total unique customers --
SELECT
    COUNT(DISTINCT customer_unique_id)
    AS total_customers
FROM olist_customers_dataset;

-- Step 21. Find customers by state --
SELECT
    customer_state,
    COUNT(DISTINCT customer_unique_id)
    AS total_customers
FROM olist_customers_dataset
GROUP BY customer_state
ORDER BY total_customers DESC;

-- Step 22. Find the top 10 cities --
SELECT
    customer_city,
    COUNT(DISTINCT customer_unique_id)
    AS total_customers
FROM olist_customers_dataset
GROUP BY customer_city
ORDER BY total_customers DESC
LIMIT 10;

-- Step 23. Find the highest-spending customers --
SELECT
    c.customer_unique_id,
    ROUND(SUM(oi.price), 2)
    AS total_spending
FROM olist_customers_dataset c
JOIN olist_orders_dataset o
ON c.customer_id = o.customer_id
JOIN olist_order_items_dataset oi
ON o.order_id = oi.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spending DESC
LIMIT 10;

-- Step 24. Identify returning customers --
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id)
    AS total_orders
FROM olist_customers_dataset c
JOIN olist_orders_dataset o
ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY total_orders DESC;

-- Step 25. Perform RFM analysis --
CREATE OR REPLACE VIEW customer_rfm_base AS
SELECT
    c.customer_unique_id,
    MAX(o.order_purchase_timestamp)
    AS last_purchase,
    COUNT(DISTINCT o.order_id)
    AS frequency,
    SUM(oi.price)
    AS monetary
FROM olist_customers_dataset c
JOIN olist_orders_dataset o
ON c.customer_id = o.customer_id
JOIN olist_order_items_dataset oi
ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id;


WITH rfm AS
(
    SELECT
        customer_unique_id,
        DATEDIFF(
            (SELECT DATE_ADD(
                MAX(order_purchase_timestamp),
                INTERVAL 1 DAY
            ) FROM olist_orders_dataset),
            last_purchase
        ) AS recency,
        frequency,
        monetary
        FROM customer_rfm_base
),
scores AS
(
    SELECT
        *,
        NTILE(5) OVER (
            ORDER BY recency DESC
        ) AS recency_score,
        NTILE(5) OVER (
            ORDER BY frequency
        ) AS frequency_score,
        NTILE(5) OVER (
            ORDER BY monetary
        ) AS monetary_score
        FROM rfm
)
SELECT *
FROM scores;
DESCRIBE product_category_name_translation;

-- PART 6 — Product performance analysis --
SELECT
    COALESCE(ct.product_category_name_english, p.product_category_name) AS category,
    ROUND(SUM(oi.price), 2) AS revenue
FROM olist_order_items_dataset oi
JOIN olist_products_dataset p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;
ALTER TABLE product_category_name_translation
RENAME COLUMN `ï»¿product_category_name` TO product_category_name;

-- Step 27. Find the best-selling products --
SELECT
    product_id,
    COUNT(*) AS units_sold,
    ROUND(SUM(price), 2) AS total_revenue
FROM olist_order_items_dataset
GROUP BY product_id
ORDER BY units_sold DESC
LIMIT 10;

-- Step 28. Rank product categories --
WITH category_sales AS
(
    SELECT
        p.product_category_name,
        SUM(oi.price) AS revenue
    FROM olist_order_items_dataset oi
    JOIN olist_products_dataset p
        ON oi.product_id = p.product_id
    GROUP BY p.product_category_name
)
SELECT
    product_category_name,
    ROUND(revenue, 2) AS revenue,
    RANK() OVER (ORDER BY revenue DESC) AS category_rank
FROM category_sales;

-- PART 7 — Seller performance analysis --
-- Step 29. Find the top 10 sellers by revenue --
SELECT
    seller_id,
    ROUND(SUM(price), 2) AS total_revenue,
    COUNT(DISTINCT order_id) AS total_orders
FROM olist_order_items_dataset
GROUP BY seller_id
ORDER BY total_revenue DESC
LIMIT 10;

-- Step 30. Find seller locations --
SELECT
    s.seller_state,
    COUNT(DISTINCT s.seller_id) AS total_sellers,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM olist_sellers_dataset s
JOIN olist_order_items_dataset oi
    ON s.seller_id = oi.seller_id
GROUP BY s.seller_state
ORDER BY total_revenue DESC;

-- Step 31. Rank sellers --
WITH seller_sales AS
(
    SELECT
        seller_id,
        SUM(price) AS revenue
    FROM olist_order_items_dataset
    GROUP BY seller_id
)
SELECT
    seller_id,
    ROUND(revenue, 2) AS revenue,
    DENSE_RANK() OVER (ORDER BY revenue DESC) AS seller_rank
FROM seller_sales;

-- PART 8 — Delivery and logistics analysis --
-- Step 32. Calculate average delivery days --
SELECT
    ROUND(
        AVG(
            DATEDIFF(
                order_delivered_customer_date,
                order_purchase_timestamp
            )
        ),
        2
    ) AS average_delivery_days
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;
  
  -- Step 33. Identify late deliveries --
  SELECT
    COUNT(*) AS late_deliveries
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND order_delivered_customer_date > order_estimated_delivery_date;
  
-- Step 34. Calculate late delivery percentage --
  SELECT
    ROUND(
        SUM(
            order_delivered_customer_date > order_estimated_delivery_date
        ) * 100.0 / COUNT(*),
        2
    ) AS late_delivery_percentage
FROM olist_orders_dataset
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;
  
  -- Step 35. Analyse delivery by state --
  SELECT
    c.customer_state,
    ROUND(
        AVG(
            DATEDIFF(
                o.order_delivered_customer_date,
                o.order_purchase_timestamp
            )
        ),
        2
    ) AS average_delivery_days
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY average_delivery_days DESC;

-- PART 9 — Customer satisfaction analysis --
-- Step 36. Calculate average review score --
SELECT
    ROUND(AVG(review_score), 2) AS average_review_score
FROM olist_order_reviews_dataset;

-- Step 37. Count ratings --
SELECT
    review_score,
    COUNT(*) AS total_reviews
FROM olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score DESC;

-- Step 38. Analyse reviews by category --
SELECT
    ct.product_category_name_english AS category,
    ROUND(AVG(r.review_score), 2) AS average_rating,
    COUNT(*) AS total_reviews
FROM olist_order_reviews_dataset r
JOIN olist_order_items_dataset oi
    ON r.order_id = oi.order_id
JOIN olist_products_dataset p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english
ORDER BY average_rating ASC;

-- PART 10 — Advanced SQL techniques --
-- Step 39. Subqueries --
SELECT
    product_id,
    price
FROM olist_order_items_dataset
WHERE price >
(
    SELECT AVG(price)
    FROM olist_order_items_dataset
)
ORDER BY price DESC;

-- Step 40. Common Table Expressions (CTEs) --
WITH product_revenue AS
(
    SELECT
        product_id,
        SUM(price) AS revenue
    FROM olist_order_items_dataset
    GROUP BY product_id
)
SELECT *
FROM product_revenue
WHERE revenue > 1000
ORDER BY revenue DESC;

-- Step 41. Window functions --
WITH customer_sales AS
(
    SELECT
        c.customer_unique_id,
        SUM(oi.price) AS total_spending
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o
        ON c.customer_id = o.customer_id
    JOIN olist_order_items_dataset oi
        ON o.order_id = oi.order_id
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    ROUND(total_spending, 2) AS spending,
    ROW_NUMBER() OVER (ORDER BY total_spending DESC) AS customer_rank
FROM customer_sales;

-- Step 42. Create reusable views --
CREATE OR REPLACE VIEW sales_summary AS
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    SUM(oi.price) AS revenue,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
    ON o.order_id = oi.order_id
GROUP BY order_month;
SELECT *
FROM sales_summary;

-- PART 11 — Customer retention and cohort analysis --
-- Step 43. Identify the first purchase month --
CREATE OR REPLACE VIEW customer_first_purchase AS
SELECT
    c.customer_unique_id,
    MIN(
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01')
    ) AS cohort_month
FROM olist_customers_dataset c
JOIN olist_orders_dataset o
    ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id;

-- Step 44. Analyse monthly customer activity --
SELECT
    c.customer_unique_id,
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS activity_month,
    fp.cohort_month
FROM olist_customers_dataset c
JOIN olist_orders_dataset o
    ON c.customer_id = o.customer_id
JOIN customer_first_purchase fp
    ON c.customer_unique_id = fp.customer_unique_id
WHERE o.order_status = 'delivered';

-- Step 45. Calculate cohort retention --
WITH customer_activity AS
(
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS activity_month,
        fp.cohort_month
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o
        ON c.customer_id = o.customer_id
    JOIN customer_first_purchase fp
        ON c.customer_unique_id = fp.customer_unique_id
    WHERE o.order_status = 'delivered'
),
cohort_counts AS
(
    SELECT
        cohort_month,
        activity_month,
        COUNT(DISTINCT customer_unique_id) AS active_customers
    FROM customer_activity
    GROUP BY cohort_month, activity_month
)
SELECT
    cohort_month,
    activity_month,
    active_customers
FROM cohort_counts
ORDER BY cohort_month, activity_month;

-- PART 12 — Business insights --
-- PART 13 — Prepare your SQL files --
-- Find the top 10 products based on total product revenue.

SELECT
    product_id,
    SUM(price) AS total_revenue 
FROM olist_order_items_dataset
GROUP BY product_id
ORDER BY total_revenue DESC
LIMIT 10;
