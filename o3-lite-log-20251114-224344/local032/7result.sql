WITH
/* delivered orders only */
delivered AS (
    SELECT order_id,
           customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),
/* delivered order items joined with the customer who bought them */
items AS (
    SELECT oi.order_id,
           oi.seller_id,
           oi.price,
           oi.freight_value,
           d.customer_id
    FROM olist_order_items       AS oi
    JOIN delivered               AS d  ON d.order_id = oi.order_id
),
/* 1) seller with most distinct customer unique IDs */
most_distinct_customers AS (
    SELECT
        i.seller_id,
        COUNT(DISTINCT c.customer_unique_id) AS value
    FROM items i
    JOIN olist_customers c
          ON c.customer_id = i.customer_id
    GROUP BY i.seller_id
    ORDER BY value DESC
    LIMIT 1
),
/* 2) seller with highest profit (price – freight_value) */
highest_profit AS (
    SELECT
        seller_id,
        ROUND(SUM(price - freight_value), 4) AS value
    FROM items
    GROUP BY seller_id
    ORDER BY value DESC
    LIMIT 1
),
/* 3) seller with most distinct orders */
most_distinct_orders AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS value
    FROM items
    GROUP BY seller_id
    ORDER BY value DESC
    LIMIT 1
),
/* 4) seller with most 5-star reviews */
most_five_star_reviews AS (
    SELECT
        i.seller_id,
        COUNT(*) AS value
    FROM items i
    JOIN olist_order_reviews r
          ON r.order_id = i.order_id
         AND r.review_score = 5
    GROUP BY i.seller_id
    ORDER BY value DESC
    LIMIT 1
)

/* assemble the requested result */
SELECT 'Most Distinct Customers' AS description,
       seller_id,
       value
FROM   most_distinct_customers

UNION ALL
SELECT 'Highest Profit',
       seller_id,
       value
FROM   highest_profit

UNION ALL
SELECT 'Most Distinct Orders',
       seller_id,
       value
FROM   most_distinct_orders

UNION ALL
SELECT 'Most 5-Star Ratings',
       seller_id,
       value
FROM   most_five_star_reviews;