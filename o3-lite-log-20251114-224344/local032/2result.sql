WITH delivered_items AS (
    /* every item that belongs to a *delivered* order */
    SELECT 
        oi.seller_id,
        oi.order_id,
        oi.price,
        oi.freight_value
    FROM olist_order_items AS oi
    JOIN olist_orders      AS o
          ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
),

/* 1. number of distinct customer_unique_id each seller has served */
customer_counts AS (
    SELECT 
        di.seller_id,
        COUNT(DISTINCT c.customer_unique_id) AS distinct_customers
    FROM delivered_items      AS di
    JOIN olist_orders         AS o  ON o.order_id   = di.order_id
    JOIN olist_customers      AS c  ON c.customer_id = o.customer_id
    GROUP BY di.seller_id
),

/* 2. total profit (price – freight_value) per seller */
profit_sums AS (
    SELECT
        seller_id,
        SUM(price - freight_value) AS profit
    FROM delivered_items
    GROUP BY seller_id
),

/* 3. number of distinct delivered orders per seller */
order_counts AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS distinct_orders
    FROM delivered_items
    GROUP BY seller_id
),

/* 4. number of 5-star reviews per seller (only for delivered orders) */
five_star_counts AS (
    SELECT
        di.seller_id,
        COUNT(*) AS five_star_reviews
    FROM delivered_items        AS di
    JOIN olist_order_reviews    AS r
          ON r.order_id = di.order_id
    WHERE r.review_score = 5
    GROUP BY di.seller_id
),

/* pick best seller for every requested metric */
best_customers AS (
    SELECT 
        'Most distinct customers'      AS description,
        seller_id,
        distinct_customers             AS value
    FROM customer_counts
    ORDER BY distinct_customers DESC, seller_id
    LIMIT 1
),
best_profit AS (
    SELECT 
        'Highest profit (price minus freight)' AS description,
        seller_id,
        ROUND(profit, 4)                       AS value
    FROM profit_sums
    ORDER BY profit DESC, seller_id
    LIMIT 1
),
best_orders AS (
    SELECT 
        'Most distinct orders'   AS description,
        seller_id,
        distinct_orders          AS value
    FROM order_counts
    ORDER BY distinct_orders DESC, seller_id
    LIMIT 1
),
best_reviews AS (
    SELECT 
        'Most 5-star reviews' AS description,
        seller_id,
        five_star_reviews     AS value
    FROM five_star_counts
    ORDER BY five_star_reviews DESC, seller_id
    LIMIT 1
)

/* final combined result */
SELECT * FROM best_customers
UNION ALL
SELECT * FROM best_profit
UNION ALL
SELECT * FROM best_orders
UNION ALL
SELECT * FROM best_reviews;