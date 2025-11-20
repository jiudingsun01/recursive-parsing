WITH base_sales AS (
    /* 1. Total sales & average item price per seller */
    SELECT
        oi.seller_id,
        COUNT(*)                          AS total_items_sold,
        SUM(oi.price)                     AS total_sales_value,
        AVG(oi.price)                     AS avg_item_price
    FROM order_items AS oi
    GROUP BY oi.seller_id
),

review_agg AS (
    /* 2. Average review score per seller */
    SELECT
        oi.seller_id,
        AVG(orv.review_score)             AS avg_review_score
    FROM order_items            AS oi
    JOIN order_reviews          AS orv
         ON oi.order_id = orv.order_id
    GROUP BY oi.seller_id
),

packing_agg AS (
    /* 3. Average packing time (days) per seller
          (time from order approval to carrier hand-off) */
    SELECT
        oi.seller_id,
        AVG(julianday(o.order_delivered_carrier_date) 
            - julianday(o.order_approved_at)) AS avg_packing_time_days
    FROM order_items AS oi
    JOIN orders      AS o
         ON oi.order_id = o.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
      AND o.order_approved_at            IS NOT NULL
    GROUP BY oi.seller_id
),

seller_category_sales AS (
    /* 4. Items sold by seller & category (English name) */
    SELECT
        oi.seller_id,
        COALESCE(pcnt.product_category_name_english,
                 p.product_category_name)     AS category_english,
        COUNT(*)                             AS items_sold_in_cat
    FROM order_items                        AS oi
    JOIN products                           AS p
         ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation AS pcnt
         ON p.product_category_name = pcnt.product_category_name
    GROUP BY oi.seller_id, category_english
),

top_category AS (
    /* 5. Pick the highest-volume category per seller */
    SELECT seller_id,
           category_english
    FROM (
        SELECT
            seller_id,
            category_english,
            items_sold_in_cat,
            ROW_NUMBER() OVER (PARTITION BY seller_id
                               ORDER BY items_sold_in_cat DESC) AS rn
        FROM seller_category_sales
    )
    WHERE rn = 1
)

SELECT
    bs.seller_id,
    tc.category_english                     AS top_product_category_english,
    bs.total_items_sold,
    ROUND(bs.total_sales_value,   4)        AS total_sales_value,
    ROUND(bs.avg_item_price,      4)        AS avg_item_price,
    ROUND(rv.avg_review_score,    4)        AS avg_review_score,
    ROUND(pk.avg_packing_time_days,4)       AS avg_packing_time_days
FROM base_sales AS bs
LEFT JOIN review_agg  AS rv ON bs.seller_id = rv.seller_id
LEFT JOIN packing_agg AS pk ON bs.seller_id = pk.seller_id
LEFT JOIN top_category AS tc ON bs.seller_id = tc.seller_id
WHERE bs.total_items_sold > 100            -- keep sellers with >100 items sold
ORDER BY bs.total_items_sold DESC;