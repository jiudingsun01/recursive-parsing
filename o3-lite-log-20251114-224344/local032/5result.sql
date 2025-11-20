WITH delivered_items AS (
    /* all items that belong to delivered orders */
    SELECT 
        oi.seller_id,
        o.order_id,
        o.customer_id,
        c.customer_unique_id,
        oi.price,
        oi.freight_value
    FROM olist_order_items   AS oi
    JOIN olist_orders        AS o ON o.order_id = oi.order_id
    JOIN olist_customers     AS c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),

/* 1. distinct customers per seller */
seller_customer_counts AS (
    SELECT seller_id,
           COUNT(DISTINCT customer_unique_id) AS cnt_customers
    FROM delivered_items
    GROUP BY seller_id
),
max_customer AS (
    SELECT 
        'Highest distinct customers' AS description,
        seller_id,
        cnt_customers AS value
    FROM seller_customer_counts
    ORDER BY cnt_customers DESC, seller_id
    LIMIT 1
),

/* 2. profit per seller (price – freight) */
seller_profit AS (
    SELECT 
        seller_id,
        ROUND(SUM(price - freight_value), 4) AS profit
    FROM delivered_items
    GROUP BY seller_id
),
max_profit AS (
    SELECT
        'Highest profit' AS description,
        seller_id,
        profit AS value
    FROM seller_profit
    ORDER BY profit DESC, seller_id
    LIMIT 1
),

/* 3. distinct orders per seller */
seller_order_counts AS (
    SELECT 
        seller_id,
        COUNT(DISTINCT order_id) AS cnt_orders
    FROM delivered_items
    GROUP BY seller_id
),
max_orders AS (
    SELECT
        'Highest distinct orders' AS description,
        seller_id,
        cnt_orders AS value
    FROM seller_order_counts
    ORDER BY cnt_orders DESC, seller_id
    LIMIT 1
),

/* 4. 5-star reviews per seller */
five_star_reviews AS (
    SELECT 
        oi.seller_id,
        COUNT(*) AS cnt_5stars
    FROM olist_order_reviews AS r
    JOIN olist_orders        AS o  ON o.order_id = r.order_id
    JOIN olist_order_items   AS oi ON oi.order_id = r.order_id
    WHERE r.review_score = 5
      AND o.order_status = 'delivered'
    GROUP BY oi.seller_id
),
max_5stars AS (
    SELECT
        'Most 5-star ratings' AS description,
        seller_id,
        cnt_5stars AS value
    FROM five_star_reviews
    ORDER BY cnt_5stars DESC, seller_id
    LIMIT 1
)

/* combine all four winners */
SELECT * FROM max_customer
UNION ALL
SELECT * FROM max_profit
UNION ALL
SELECT * FROM max_orders
UNION ALL
SELECT * FROM max_5stars;