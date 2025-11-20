WITH seller_sales AS (
    /* 1. Basic commercial metrics per seller */
    SELECT
        oi.seller_id,
        COUNT(*)                         AS total_products_sold,
        SUM(oi.price)                    AS total_sales_amount,
        AVG(oi.price)                    AS avg_item_price
    FROM order_items AS oi
    GROUP BY oi.seller_id
),

seller_reviews AS (
    /* 2. Mean review score per seller */
    SELECT
        oi.seller_id,
        AVG(orv.review_score)            AS avg_review_score
    FROM order_items  AS oi
    JOIN order_reviews AS orv
         ON oi.order_id = orv.order_id
    GROUP BY oi.seller_id
),

seller_packing AS (
    /* 3. Average packing time (purchase ➜ carrier hand-off) in days */
    SELECT
        oi.seller_id,
        AVG(
            julianday(o.order_delivered_carrier_date) -
            julianday(o.order_purchase_timestamp)
        )                                AS avg_packing_time_days
    FROM order_items AS oi
    JOIN orders AS o
         ON oi.order_id = o.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
    GROUP BY oi.seller_id
),

seller_category_ranked AS (
    /* 4. Quantity sold per product category (English) and seller,
          ranked so we can pick the top one */
    SELECT
        oi.seller_id,
        pct.product_category_name_english,
        COUNT(*)                         AS qty_sold,
        ROW_NUMBER() OVER (
            PARTITION BY oi.seller_id
            ORDER BY COUNT(*) DESC
        )                                AS rn
    FROM order_items AS oi
    JOIN products AS p
         ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation AS pct
         ON p.product_category_name = pct.product_category_name
    GROUP BY oi.seller_id, pct.product_category_name_english
)

SELECT
    ss.seller_id,
    ss.total_products_sold,
    ROUND(ss.total_sales_amount,      4) AS total_sales_amount,
    ROUND(ss.avg_item_price,          4) AS avg_item_price,
    ROUND(sr.avg_review_score,        4) AS avg_review_score,
    ROUND(sp.avg_packing_time_days,   4) AS avg_packing_time_days,
    scr.product_category_name_english AS top_category_english
FROM seller_sales AS ss
LEFT JOIN seller_reviews        AS sr  ON sr.seller_id  = ss.seller_id
LEFT JOIN seller_packing        AS sp  ON sp.seller_id  = ss.seller_id
LEFT JOIN seller_category_ranked AS scr ON scr.seller_id = ss.seller_id
                                         AND scr.rn = 1          -- keep highest-volume category
WHERE ss.total_products_sold > 100        -- sellers with more than 100 items sold
ORDER BY ss.total_products_sold DESC;