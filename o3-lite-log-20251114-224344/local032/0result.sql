WITH base_delivered AS (
    /* every item that belongs to a delivered order, already linked to the
       customer unique id – this will be reused for every metric            */
    SELECT  oi.seller_id,
            oi.order_id,
            c.customer_unique_id,
            oi.price,
            oi.freight_value
    FROM   olist_order_items   AS oi
    JOIN   olist_orders        AS o  ON o.order_id = oi.order_id
    JOIN   olist_customers     AS c  ON c.customer_id = o.customer_id
    WHERE  o.order_status = 'delivered'
),

/* 1. distinct customers per seller */
cust_per_seller AS (
    SELECT seller_id,
           COUNT(DISTINCT customer_unique_id) AS cnt
    FROM   base_delivered
    GROUP  BY seller_id
    ORDER  BY cnt DESC, seller_id
    LIMIT  1
),

/* 2. total profit (price – freight) per seller */
profit_per_seller AS (
    SELECT seller_id,
           SUM(price - freight_value) AS profit
    FROM   base_delivered
    GROUP  BY seller_id
    ORDER  BY profit DESC, seller_id
    LIMIT  1
),

/* 3. distinct orders per seller */
orders_per_seller AS (
    SELECT seller_id,
           COUNT(DISTINCT order_id) AS cnt
    FROM   base_delivered
    GROUP  BY seller_id
    ORDER  BY cnt DESC, seller_id
    LIMIT  1
),

/* 4. five-star reviews per seller */
five_star_per_seller AS (
    SELECT bd.seller_id,
           COUNT(DISTINCT bd.order_id) AS cnt
    FROM   base_delivered AS bd
    JOIN   olist_order_reviews AS r
           ON r.order_id = bd.order_id
          AND r.review_score = 5
    GROUP  BY bd.seller_id
    ORDER  BY cnt DESC, seller_id
    LIMIT  1
)

/* final report with the requested labels */
SELECT 'Most distinct customer unique IDs' AS description,
       seller_id,
       cnt AS value
FROM   cust_per_seller

UNION ALL
SELECT 'Highest profit',
       seller_id,
       ROUND(profit, 4)               -- keep 4 decimals if any
FROM   profit_per_seller

UNION ALL
SELECT 'Most distinct orders',
       seller_id,
       cnt
FROM   orders_per_seller

UNION ALL
SELECT 'Most 5-star ratings',
       seller_id,
       cnt
FROM   five_star_per_seller;