WITH category_orders AS (
    /* distinct pairs of order and product category */
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name
    FROM olist_order_items AS oi
    JOIN olist_products     AS p ON p.product_id = oi.product_id
    WHERE p.product_category_name IS NOT NULL
),

category_payments AS (
    /* attach every payment of each order to its product categories */
    SELECT
        co.product_category_name,
        op.payment_type
    FROM category_orders         AS co
    JOIN olist_order_payments    AS op ON op.order_id = co.order_id
),

ranked_payments AS (
    /* count payments per (category, payment_type) and rank them inside each category */
    SELECT
        cp.product_category_name,
        cp.payment_type,
        COUNT(*) AS payments_cnt,
        ROW_NUMBER() OVER (
            PARTITION BY cp.product_category_name
            ORDER BY COUNT(*) DESC, cp.payment_type
        ) AS rn
    FROM category_payments AS cp
    GROUP BY cp.product_category_name, cp.payment_type
)

SELECT
    COALESCE(t.product_category_name_english,
             rp.product_category_name) AS product_category,
    rp.payment_type                  AS most_common_payment_type,
    rp.payments_cnt                  AS payments_made
FROM ranked_payments AS rp
LEFT JOIN product_category_name_translation AS t
       ON t.product_category_name = rp.product_category_name
WHERE rp.rn = 1                       -- keep only the most used payment type per category
ORDER BY rp.payments_cnt DESC         -- pick categories with highest payment counts
LIMIT 3;