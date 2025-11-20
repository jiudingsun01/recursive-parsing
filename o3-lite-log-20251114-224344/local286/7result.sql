WITH
/* 1. basic sales metrics per seller */
seller_sales AS (
    SELECT
        oi.seller_id,
        COUNT(*)                      AS items_sold,
        SUM(oi.price)                 AS total_sales,
        AVG(oi.price)                 AS avg_item_price
    FROM order_items AS oi
    GROUP BY oi.seller_id
),

/* 2. average review score per seller */
seller_reviews AS (
    SELECT
        oi.seller_id,
        AVG(orv.review_score)         AS avg_review_score
    FROM order_items               AS oi
    JOIN order_reviews             AS orv ON orv."order_id" = oi."order_id"
    GROUP BY oi.seller_id
),

/* 3. average packing time (purchase → carrier) per seller, in days */
seller_packing_time AS (
    SELECT
        oi.seller_id,
        AVG(
            julianday(o.order_delivered_carrier_date) -
            julianday(o.order_purchase_timestamp)
        )                             AS avg_packing_time_days
    FROM order_items  AS oi
    JOIN orders       AS o  ON o."order_id" = oi."order_id"
    WHERE o.order_delivered_carrier_date IS NOT NULL
      AND o.order_purchase_timestamp    IS NOT NULL
    GROUP BY oi.seller_id
),

/* 4. quantity sold per seller × product category */
category_qty AS (
    SELECT
        oi.seller_id,
        p.product_category_name,
        COUNT(*)                      AS qty
    FROM order_items  AS oi
    JOIN products     AS p ON p.product_id = oi.product_id
    GROUP BY oi.seller_id, p.product_category_name
),

/* 5. pick the top-selling English category for each seller */
seller_top_category AS (
    SELECT
        cq.seller_id,
        pct.product_category_name_english AS top_category_english,
        ROW_NUMBER() OVER (
            PARTITION BY cq.seller_id
            ORDER BY cq.qty DESC
        ) AS rn
    FROM category_qty AS cq
    LEFT JOIN product_category_name_translation AS pct
           ON pct.product_category_name = cq.product_category_name
)

/* 6. final report */
SELECT
    ss.seller_id,
    ss.items_sold,
    ROUND(ss.total_sales,4)           AS total_sales,
    ROUND(ss.avg_item_price,4)        AS avg_item_price,
    ROUND(sr.avg_review_score,4)      AS avg_review_score,
    ROUND(sp.avg_packing_time_days,4) AS avg_packing_time_days,
    stc.top_category_english
FROM seller_sales AS ss
LEFT JOIN seller_reviews      AS sr  ON sr.seller_id  = ss.seller_id
LEFT JOIN seller_packing_time AS sp  ON sp.seller_id  = ss.seller_id
LEFT JOIN (
    SELECT seller_id, top_category_english
    FROM   seller_top_category
    WHERE  rn = 1                      -- keep only best-selling category per seller
) AS stc ON stc.seller_id = ss.seller_id
WHERE ss.items_sold > 100              -- sellers with >100 items sold
ORDER BY ss.total_sales DESC;