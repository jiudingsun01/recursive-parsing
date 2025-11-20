WITH order_category AS (
    /* link each order to the product categories it contains
       – use DISTINCT so each (order, category) pair appears once */
    SELECT DISTINCT
        oi.order_id,
        p.product_category_name
    FROM olist_order_items        AS oi
    JOIN olist_products           AS p  ON p.product_id = oi.product_id
    WHERE p.product_category_name IS NOT NULL
),
category_payment_counts AS (
    /* count how many payment records of each type are tied to each category */
    SELECT
        oc.product_category_name,
        op.payment_type,
        COUNT(*) AS payment_cnt
    FROM order_category           AS oc
    JOIN olist_order_payments     AS op ON op.order_id = oc.order_id
    GROUP BY
        oc.product_category_name,
        op.payment_type
),
ranked AS (
    /* rank payment types inside each category by their frequency */
    SELECT
        cpc.*,
        ROW_NUMBER() OVER (
            PARTITION BY cpc.product_category_name
            ORDER BY cpc.payment_cnt DESC, cpc.payment_type
        ) AS rn
    FROM category_payment_counts cpc
),
best_payment AS (
    /* keep only the most-common payment type per category */
    SELECT
        product_category_name,
        payment_type,
        payment_cnt
    FROM ranked
    WHERE rn = 1
)
SELECT
    COALESCE(t.product_category_name_english, bp.product_category_name) AS product_category,
    bp.payment_type,
    bp.payment_cnt AS num_payments
FROM best_payment                        AS bp
LEFT JOIN product_category_name_translation AS t
       ON t.product_category_name = bp.product_category_name
ORDER BY
    bp.payment_cnt DESC
LIMIT 3;