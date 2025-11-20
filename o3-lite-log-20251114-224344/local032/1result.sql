WITH delivered_orders AS (
    SELECT 
        order_id,
        customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),

/* 1. Seller with most distinct customer_unique_id */
unique_customers_stats AS (
    SELECT
        oi.seller_id,
        COUNT(DISTINCT c.customer_unique_id) AS unique_customers
    FROM delivered_orders d
    JOIN olist_order_items      oi ON oi.order_id = d.order_id
    JOIN olist_customers        c  ON c.customer_id = d.customer_id
    GROUP BY oi.seller_id
),
top_unique_customers AS (
    SELECT
        seller_id,
        unique_customers AS value,
        'Most Unique Customers' AS description
    FROM unique_customers_stats
    ORDER BY unique_customers DESC
    LIMIT 1
),

/* 2. Seller with highest profit (price – freight_value) */
profit_stats AS (
    SELECT
        oi.seller_id,
        SUM(oi.price - oi.freight_value) AS total_profit
    FROM delivered_orders d
    JOIN olist_order_items oi ON oi.order_id = d.order_id
    GROUP BY oi.seller_id
),
top_profit AS (
    SELECT
        seller_id,
        total_profit AS value,
        'Highest Profit' AS description
    FROM profit_stats
    ORDER BY total_profit DESC
    LIMIT 1
),

/* 3. Seller with most distinct orders */
orders_stats AS (
    SELECT
        oi.seller_id,
        COUNT(DISTINCT oi.order_id) AS orders_count
    FROM delivered_orders d
    JOIN olist_order_items oi ON oi.order_id = d.order_id
    GROUP BY oi.seller_id
),
top_orders AS (
    SELECT
        seller_id,
        orders_count AS value,
        'Most Orders' AS description
    FROM orders_stats
    ORDER BY orders_count DESC
    LIMIT 1
),

/* 4. Seller with most 5-star ratings */
five_star_stats AS (
    SELECT
        oi.seller_id,
        COUNT(DISTINCT rv.review_id) AS five_star_reviews
    FROM delivered_orders d
    JOIN olist_order_reviews rv ON rv.order_id = d.order_id
    JOIN olist_order_items   oi ON oi.order_id = d.order_id
    WHERE rv.review_score = 5
    GROUP BY oi.seller_id
),
top_five_star AS (
    SELECT
        seller_id,
        five_star_reviews AS value,
        'Most 5-Star Reviews' AS description
    FROM five_star_stats
    ORDER BY five_star_reviews DESC
    LIMIT 1
)

/* Combine all four winners */
SELECT * FROM top_unique_customers
UNION ALL
SELECT * FROM top_profit
UNION ALL
SELECT * FROM top_orders
UNION ALL
SELECT * FROM top_five_star;