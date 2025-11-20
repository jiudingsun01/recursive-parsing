WITH
/* 1. Basic sales metrics per seller */
seller_item_stats AS (
    SELECT
        oi.seller_id,
        COUNT(*)                          AS total_items_sold,
        SUM(oi.price)                     AS total_sales,
        AVG(oi.price)                     AS avg_item_price
    FROM order_items AS oi
    GROUP BY oi.seller_id
),

/* 2. Review performance per seller */
seller_review_stats AS (
    SELECT
        oi.seller_id,
        AVG(orw.review_score)             AS avg_review_score
    FROM order_items           AS oi
    JOIN order_reviews         AS orw ON oi.order_id = orw.order_id
    GROUP BY oi.seller_id
),

/* 3. Average packing-time (shipping_limit_date – order_approved_at) in days */
seller_packing_stats AS (
    SELECT
        oi.seller_id,
        AVG(julianday(oi.shipping_limit_date) -
            julianday(ord.order_approved_at)) AS avg_packing_days
    FROM order_items  AS oi
    JOIN orders       AS ord ON oi.order_id = ord.order_id
    WHERE ord.order_approved_at IS NOT NULL
    GROUP BY oi.seller_id
),

/* 4. Items sold per (seller, English category) */
seller_category_sales AS (
    SELECT
        oi.seller_id,
        COALESCE(pcnt.product_category_name_english,
                 p.product_category_name,
                 'unknown')                AS category_eng,
        COUNT(*)                          AS category_sales_cnt
    FROM order_items                       AS oi
    JOIN products                          AS p
         ON p.product_id = oi.product_id
    LEFT JOIN product_category_name_translation AS pcnt
         ON pcnt.product_category_name = p.product_category_name
    GROUP BY oi.seller_id, category_eng
),

/* 5. Pick the best-selling English category for every seller */
top_category_per_seller AS (
    SELECT seller_id,
           category_eng   AS top_category_english
    FROM (
        SELECT *,
               ROW_NUMBER() OVER (PARTITION BY seller_id
                                  ORDER BY category_sales_cnt DESC) AS rn
        FROM seller_category_sales
    )
    WHERE rn = 1
)

/* Final report */
SELECT
    sis.seller_id,
    sis.total_items_sold,
    ROUND(sis.total_sales,       4) AS total_sales,
    ROUND(sis.avg_item_price,    4) AS avg_item_price,
    ROUND(srs.avg_review_score,  4) AS avg_review_score,
    ROUND(sps.avg_packing_days,  4) AS avg_packing_days,
    tcps.top_category_english
FROM seller_item_stats        AS sis
LEFT JOIN seller_review_stats AS srs  ON srs.seller_id = sis.seller_id
LEFT JOIN seller_packing_stats AS sps ON sps.seller_id = sis.seller_id
LEFT JOIN top_category_per_seller AS tcps
       ON tcps.seller_id = sis.seller_id
WHERE sis.total_items_sold > 100
ORDER BY sis.total_sales DESC;