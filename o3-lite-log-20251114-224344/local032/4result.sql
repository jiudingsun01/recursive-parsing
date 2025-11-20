WITH delivered_orders AS (
    SELECT 
        order_id,
        customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),
order_items_delivered AS (
    SELECT 
        i.order_id,
        i.seller_id,
        i.price,
        i.freight_value,
        d.customer_id
    FROM olist_order_items  i
    JOIN delivered_orders   d  ON d.order_id = i.order_id
),
seller_metrics AS (          -- customers, profit, orders
    SELECT
        oid.seller_id,
        COUNT( DISTINCT c.customer_unique_id )                      AS num_distinct_customers,
        SUM( oid.price - oid.freight_value )                        AS total_profit,
        COUNT( DISTINCT oid.order_id )                              AS num_distinct_orders
    FROM order_items_delivered  oid
    JOIN olist_customers        c  ON c.customer_id = oid.customer_id
    GROUP BY oid.seller_id
),
seller_reviews AS (           -- 5-star reviews
    SELECT
        oid.seller_id,
        COUNT(*) AS num_5star_reviews
    FROM order_items_delivered  oid
    JOIN olist_order_reviews    r
          ON r.order_id = oid.order_id
         AND r.review_score = 5
    GROUP BY oid.seller_id
),
max_customers AS (
    SELECT
        'Most distinct customers' AS description,
        seller_id,
        num_distinct_customers    AS value
    FROM seller_metrics
    ORDER BY num_distinct_customers DESC
    LIMIT 1
),
max_profit AS (
    SELECT
        'Highest profit' AS description,
        seller_id,
        total_profit     AS value
    FROM seller_metrics
    ORDER BY total_profit DESC
    LIMIT 1
),
max_orders AS (
    SELECT
        'Most distinct orders' AS description,
        seller_id,
        num_distinct_orders    AS value
    FROM seller_metrics
    ORDER BY num_distinct_orders DESC
    LIMIT 1
),
max_5star AS (
    SELECT
        'Most 5-star reviews'  AS description,
        seller_id,
        num_5star_reviews      AS value
    FROM seller_reviews
    ORDER BY num_5star_reviews DESC
    LIMIT 1
)
SELECT * FROM max_customers
UNION ALL
SELECT * FROM max_profit
UNION ALL
SELECT * FROM max_orders
UNION ALL
SELECT * FROM max_5star;