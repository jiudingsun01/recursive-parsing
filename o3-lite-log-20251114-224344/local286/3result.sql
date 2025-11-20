WITH seller_item_stats AS (
    /* 1.  Basic sales metrics per seller */
    SELECT
        oi.seller_id,
        COUNT(*)                           AS total_items_sold,
        SUM(oi.price)                      AS total_sales_value,
        AVG(oi.price)                      AS avg_item_price
    FROM order_items AS oi
    GROUP BY oi.seller_id
),
packing AS (
    /* 2.  Average packing time (purchase ➜ carrier) in days */
    SELECT
        oi.seller_id,
        AVG(
            julianday(o.order_delivered_carrier_date) -
            julianday(o.order_purchase_timestamp)
        ) AS avg_packing_time_days
    FROM order_items AS oi
    JOIN orders AS o
          ON o.order_id = oi.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
    GROUP BY oi.seller_id
),
reviews_per_seller AS (
    /* 3.  Average review score per seller
           (distinct order-level to avoid double-counting multi-item orders) */
    SELECT
        so.seller_id,
        AVG(r.review_score) AS avg_review_score
    FROM (
        SELECT DISTINCT
               oi.seller_id,
               oi.order_id
        FROM order_items AS oi
    ) AS so
    JOIN order_reviews AS r
         ON r.order_id = so.order_id
    GROUP BY so.seller_id
),
category_sales AS (
    /* 4.  Units sold by seller & product category (English) */
    SELECT
        oi.seller_id,
        pct.product_category_name_english            AS category_english,
        COUNT(*)                                     AS items_sold_category,
        ROW_NUMBER() OVER (
            PARTITION BY oi.seller_id
            ORDER BY COUNT(*) DESC
        )                                            AS rn
    FROM order_items                 AS oi
    JOIN products                    AS p
         ON p.product_id = oi.product_id
    LEFT JOIN product_category_name_translation AS pct
         ON pct.product_category_name = p.product_category_name
    GROUP BY
        oi.seller_id,
        category_english
),
top_category AS (
    /* 5.  Keep only the highest-volume category per seller */
    SELECT
        seller_id,
        category_english AS top_category
    FROM category_sales
    WHERE rn = 1
)

SELECT
    s.seller_id,
    s.total_items_sold,
    ROUND(s.total_sales_value, 4)          AS total_sales_value,
    ROUND(s.avg_item_price, 4)             AS avg_item_price,
    ROUND(r.avg_review_score, 4)           AS avg_review_score,
    ROUND(p.avg_packing_time_days, 4)      AS avg_packing_time_days,
    t.top_category                         AS highest_volume_category
FROM seller_item_stats  AS s
LEFT JOIN packing        AS p ON p.seller_id = s.seller_id
LEFT JOIN reviews_per_seller AS r ON r.seller_id = s.seller_id
LEFT JOIN top_category   AS t ON t.seller_id = s.seller_id
WHERE s.total_items_sold > 100
ORDER BY s.total_items_sold DESC;