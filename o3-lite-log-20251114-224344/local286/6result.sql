WITH
/* 1.  Order items joined with product and English category name */
order_items_enriched AS (
    SELECT
        oi.seller_id,
        oi.order_id,
        oi.price,
        p.product_category_name,
        COALESCE(pcnt.product_category_name_english, 'unknown') AS product_category_name_english
    FROM order_items               AS oi
    LEFT JOIN products             AS p    ON p.product_id = oi.product_id
    LEFT JOIN product_category_name_translation  AS pcnt
           ON pcnt.product_category_name = p.product_category_name
),

/* 2.  Basic sales figures per seller */
seller_sales AS (
    SELECT
        seller_id,
        COUNT(*)                       AS total_products_sold,
        SUM(price)                     AS total_sales,
        AVG(price)                     AS avg_item_price
    FROM order_items_enriched
    GROUP BY seller_id
    HAVING total_products_sold > 100          -- keep only active sellers
),

/* 3.  Average packing time (purchase → carrier) in days */
seller_packing AS (
    SELECT
        oi.seller_id,
        AVG( julianday(o.order_delivered_carrier_date) 
            - julianday(o.order_purchase_timestamp) ) AS avg_packing_time_days
    FROM order_items       AS oi
    JOIN orders            AS o  ON o.order_id = oi.order_id
    WHERE o.order_delivered_carrier_date IS NOT NULL
    GROUP BY oi.seller_id
),

/* 4.  Average review score per seller */
seller_reviews AS (
    SELECT
        oi.seller_id,
        AVG(orv.review_score) AS avg_review_score
    FROM order_items       AS oi
    JOIN order_reviews     AS orv ON orv.order_id = oi.order_id
    GROUP BY oi.seller_id
),

/* 5.  Determine the top-selling English category for every seller */
seller_top_category AS (
    SELECT
        seller_id,
        product_category_name_english,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY seller_id ORDER BY cnt DESC) AS rn
    FROM (
        SELECT
            seller_id,
            product_category_name_english,
            COUNT(*) AS cnt
        FROM order_items_enriched
        GROUP BY seller_id, product_category_name_english
    )
)

/* 6.  Final report */
SELECT
    ss.seller_id,
    ss.total_products_sold,
    ROUND(ss.total_sales, 4)              AS total_sales,
    ROUND(ss.avg_item_price, 4)           AS avg_item_price,
    ROUND(sr.avg_review_score, 4)         AS avg_review_score,
    ROUND(sp.avg_packing_time_days, 4)    AS avg_packing_time_days,
    stc.product_category_name_english     AS top_category_english,
    stc.cnt                               AS top_category_sales
FROM seller_sales          AS ss
LEFT JOIN seller_reviews   AS sr  ON sr.seller_id = ss.seller_id
LEFT JOIN seller_packing   AS sp  ON sp.seller_id = ss.seller_id
LEFT JOIN seller_top_category AS stc
       ON stc.seller_id = ss.seller_id AND stc.rn = 1
ORDER BY ss.total_products_sold DESC;