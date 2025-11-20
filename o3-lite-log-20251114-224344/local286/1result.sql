WITH base AS (
    /* Gathers every item sold with its main characteristics */
    SELECT
        oi.seller_id,
        oi.order_id,
        oi.price,
        p.product_category_name,
        pt.product_category_name_english,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        r.review_score
    FROM order_items                       AS oi
    JOIN orders                            AS o   ON o.order_id = oi.order_id
    LEFT JOIN order_reviews                AS r   ON r.order_id = oi.order_id
    LEFT JOIN products                     AS p   ON p.product_id = oi.product_id
    LEFT JOIN product_category_name_translation  AS pt
                                                ON pt.product_category_name = p.product_category_name
),
/* Total sales of each category for every seller */
seller_category AS (
    SELECT
        seller_id,
        product_category_name_english        AS category_english,
        COUNT(*)                             AS category_sales
    FROM base
    GROUP BY seller_id, category_english
),
/* Rank categories inside every seller so we can pick the top‐selling one */
seller_category_rank AS (
    SELECT
        seller_id,
        category_english,
        category_sales,
        ROW_NUMBER() OVER (PARTITION BY seller_id
                           ORDER BY category_sales DESC) AS rn
    FROM seller_category
),
/* Main performance metrics for every seller */
seller_agg AS (
    SELECT
        seller_id,
        COUNT(*)                                                AS total_products_sold,
        SUM(price)                                              AS total_sales,
        AVG(price)                                              AS avg_item_price,
        AVG(review_score)                                       AS avg_review_score,
        AVG(julianday(order_delivered_carrier_date) -
            julianday(order_approved_at))                       AS avg_packing_time_days
    FROM base
    GROUP BY seller_id
    HAVING total_products_sold > 100         -- keep only sellers with >100 items sold
)
/* Final report assembling everything together */
SELECT
    sa.seller_id,
    sa.total_products_sold,
    ROUND(sa.total_sales,4)               AS total_sales,
    ROUND(sa.avg_item_price,4)            AS avg_item_price,
    ROUND(sa.avg_review_score,4)          AS avg_review_score,
    ROUND(sa.avg_packing_time_days,4)     AS avg_packing_time_days,
    scr.category_english                  AS top_category_english,
    scr.category_sales                    AS top_category_sales
FROM seller_agg                AS sa
LEFT JOIN seller_category_rank AS scr
       ON  scr.seller_id = sa.seller_id
       AND scr.rn        = 1              -- only the highest-volume category
ORDER BY sa.total_products_sold DESC;