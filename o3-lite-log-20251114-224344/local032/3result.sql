WITH delivered_orders AS (
    SELECT 
        order_id,
        customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),
order_items_delivered AS (
    SELECT 
        oi.*,
        d.customer_id
    FROM olist_order_items  AS oi
    JOIN delivered_orders   AS d
           ON d.order_id = oi.order_id
),
/* 1. distinct customer (unique‐id) count per seller */
seller_customer_counts AS (
    SELECT 
        oid.seller_id,
        COUNT(DISTINCT c.customer_unique_id) AS distinct_customers
    FROM order_items_delivered AS oid
    JOIN olist_customers      AS c
           ON c.customer_id = oid.customer_id
    GROUP BY oid.seller_id
),
/* 2. profit (price – freight) per seller */
seller_profit AS (
    SELECT 
        seller_id,
        SUM(price - freight_value) AS profit
    FROM order_items_delivered
    GROUP BY seller_id
),
/* 3. distinct order count per seller */
seller_order_counts AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS distinct_orders
    FROM order_items_delivered
    GROUP BY seller_id
),
/* 4. five-star review count per seller */
seller_five_star AS (
    SELECT
        oid.seller_id,
        COUNT(*) AS five_star_reviews
    FROM olist_order_reviews  AS r
    JOIN delivered_orders     AS d
           ON d.order_id = r.order_id
    JOIN olist_order_items    AS oid
           ON oid.order_id = r.order_id
    WHERE r.review_score = 5
    GROUP BY oid.seller_id
),
/* take maximum(s) for each metric */
max_customer AS (
    SELECT seller_id, distinct_customers
    FROM   seller_customer_counts
    WHERE  distinct_customers = (SELECT MAX(distinct_customers) FROM seller_customer_counts)
),
max_profit AS (
    SELECT seller_id, profit
    FROM   seller_profit
    WHERE  profit = (SELECT MAX(profit) FROM seller_profit)
),
max_orders AS (
    SELECT seller_id, distinct_orders
    FROM   seller_order_counts
    WHERE  distinct_orders = (SELECT MAX(distinct_orders) FROM seller_order_counts)
),
max_five_star AS (
    SELECT seller_id, five_star_reviews
    FROM   seller_five_star
    WHERE  five_star_reviews = (SELECT MAX(five_star_reviews) FROM seller_five_star)
)
/* final presentation */
SELECT 'Highest distinct customers' AS achievement,
       seller_id,
       distinct_customers            AS value
FROM   max_customer

UNION ALL
SELECT 'Highest profit',
       seller_id,
       ROUND(profit, 4)              -- keep up to 4 decimals if any
FROM   max_profit

UNION ALL
SELECT 'Highest distinct orders',
       seller_id,
       distinct_orders               AS value
FROM   max_orders

UNION ALL
SELECT 'Most 5-star reviews',
       seller_id,
       five_star_reviews             AS value
FROM   max_five_star;