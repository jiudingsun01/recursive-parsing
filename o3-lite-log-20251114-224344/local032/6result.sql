WITH delivered_orders AS (
    SELECT order_id,
           customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),
items_delivered AS (
    SELECT oi.*,
           o.customer_id
    FROM olist_order_items  AS oi
    JOIN delivered_orders   AS o
      ON oi.order_id = o.order_id
),
/* 1. Seller with the highest number of distinct customer_unique_id */
seller_customer_counts AS (
    SELECT id.seller_id,
           COUNT(DISTINCT c.customer_unique_id) AS distinct_customers
    FROM items_delivered AS id
    JOIN olist_customers AS c
      ON id.customer_id = c.customer_id
    GROUP BY id.seller_id
),
top_distinct_customers AS (
    SELECT
        'Most distinct customers'      AS description,
        seller_id,
        distinct_customers             AS value
    FROM seller_customer_counts
    ORDER BY distinct_customers DESC, seller_id
    LIMIT 1
),
/* 2. Seller with the highest profit (Σ(price – freight_value)) */
seller_profit AS (
    SELECT seller_id,
           SUM(price - freight_value) AS profit
    FROM items_delivered
    GROUP BY seller_id
),
top_profit AS (
    SELECT
        'Highest profit'               AS description,
        seller_id,
        ROUND(profit, 4)               AS value
    FROM seller_profit
    ORDER BY profit DESC, seller_id
    LIMIT 1
),
/* 3. Seller with the highest number of distinct orders */
seller_orders AS (
    SELECT seller_id,
           COUNT(DISTINCT order_id)    AS order_count
    FROM items_delivered
    GROUP BY seller_id
),
top_orders AS (
    SELECT
        'Most distinct orders'         AS description,
        seller_id,
        order_count                    AS value
    FROM seller_orders
    ORDER BY order_count DESC, seller_id
    LIMIT 1
),
/* 4. Seller with the most 5-star reviews */
seller_five_star_reviews AS (
    SELECT DISTINCT oi.seller_id,
                    orv.review_id
    FROM olist_order_reviews AS orv
    JOIN delivered_orders    AS o
      ON o.order_id = orv.order_id
    JOIN olist_order_items   AS oi
      ON oi.order_id = orv.order_id
    WHERE orv.review_score = 5
),
five_star_counts AS (
    SELECT seller_id,
           COUNT(review_id)            AS five_star_reviews
    FROM seller_five_star_reviews
    GROUP BY seller_id
),
top_five_stars AS (
    SELECT
        'Most 5-star reviews'          AS description,
        seller_id,
        five_star_reviews              AS value
    FROM five_star_counts
    ORDER BY five_star_reviews DESC, seller_id
    LIMIT 1
)
/* Final result */
SELECT * FROM top_distinct_customers
UNION ALL
SELECT * FROM top_profit
UNION ALL
SELECT * FROM top_orders
UNION ALL
SELECT * FROM top_five_stars;