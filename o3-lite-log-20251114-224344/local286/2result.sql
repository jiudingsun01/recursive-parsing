WITH order_data AS (
    /* All items sold by each seller (1 row = 1 product unit) */
    SELECT
        oi.order_id,
        oi.seller_id,
        oi.product_id,
        oi.price
    FROM order_items AS oi
),
seller_sales AS (
    /* Core sales metrics – keep only sellers with > 100 units sold */
    SELECT
        seller_id,
        COUNT(*)                           AS total_products_sold,
        SUM(price)                         AS total_sales_value,
        AVG(price)                         AS average_item_price
    FROM order_data
    GROUP BY seller_id
    HAVING COUNT(*) > 100
),
seller_reviews AS (
    /* Average review score per seller */
    SELECT
        oi.seller_id,
        AVG(orv.review_score) AS average_review_score
    FROM order_items          AS oi
    JOIN order_reviews        AS orv  ON oi.order_id = orv.order_id
    GROUP BY oi.seller_id
),
packing_times AS (
    /* Average packing time (days between order approval and carrier hand-off) */
    SELECT
        oi.seller_id,
        AVG(julianday(o.order_delivered_carrier_date) -
            julianday(o.order_approved_at)) AS avg_packing_time_days
    FROM order_items AS oi
    JOIN orders      AS o  ON oi.order_id = o.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
      AND o.order_approved_at           IS NOT NULL
    GROUP BY oi.seller_id
),
seller_category_counts AS (
    /* Quantity sold per (seller, product category in English) */
    SELECT
        oi.seller_id,
        pct.product_category_name_english     AS category_english,
        COUNT(*)                              AS category_qty,
        ROW_NUMBER() OVER (
            PARTITION BY oi.seller_id
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM order_items AS oi
    JOIN products     AS p   ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation AS pct
           ON p.product_category_name = pct.product_category_name
    GROUP BY
        oi.seller_id,
        pct.product_category_name_english
),
top_category AS (
    /* Keep only the best-selling category per seller */
    SELECT
        seller_id,
        category_english
    FROM seller_category_counts
    WHERE rn = 1
)

SELECT
    ss.seller_id,
    ss.total_products_sold,
    ROUND(ss.total_sales_value,   4) AS total_sales_value,
    ROUND(ss.average_item_price,  4) AS average_item_price,
    ROUND(sr.average_review_score,4) AS average_review_score,
    ROUND(pt.avg_packing_time_days,4) AS average_packing_time_days,
    tc.category_english              AS top_product_category_english
FROM seller_sales  AS ss
LEFT JOIN seller_reviews AS sr ON ss.seller_id = sr.seller_id
LEFT JOIN packing_times  AS pt ON ss.seller_id = pt.seller_id
LEFT JOIN top_category   AS tc ON ss.seller_id = tc.seller_id
ORDER BY ss.total_products_sold DESC;