WITH category_order_payments AS (
    /* Link every order payment to all product categories present in that order */
    SELECT
        p.product_category_name      AS category,
        op.payment_type,
        op.order_id
    FROM olist_order_items          AS oi
    JOIN olist_products             AS p  ON p.product_id = oi.product_id
    JOIN olist_order_payments       AS op ON op.order_id   = oi.order_id
    WHERE p.product_category_name IS NOT NULL
),
cat_payment_counts AS (
    /* Count (distinct) payments of each type per category */
    SELECT
        category,
        payment_type,
        COUNT(DISTINCT order_id)     AS payments_cnt
    FROM category_order_payments
    GROUP BY category, payment_type
),
cat_top_payment AS (
    /* Keep, for every category, only its most frequent payment type */
    SELECT
        category,
        payment_type,
        payments_cnt,
        ROW_NUMBER() OVER (PARTITION BY category
                           ORDER BY payments_cnt DESC) AS rn
    FROM cat_payment_counts
)
SELECT
    category                    AS product_category_name,
    payment_type                AS most_common_payment_type,
    payments_cnt                AS number_of_payments
FROM cat_top_payment
WHERE rn = 1                    -- most common payment type per category
ORDER BY payments_cnt DESC      -- highest counts first
LIMIT 3;                        -- top three categories