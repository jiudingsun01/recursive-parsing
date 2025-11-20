WITH payment_counts AS (
    /* count how many payment records exist for each
       (product_category, payment_type) pair */
    SELECT
        pr."product_category_name"          AS category_pt,
        p."payment_type",
        COUNT(*)                            AS payment_count
    FROM "olist_order_payments"   AS p
    JOIN "olist_orders"           AS o  ON o."order_id" = p."order_id"
    JOIN "olist_order_items"      AS oi ON oi."order_id" = o."order_id"
    JOIN "olist_products"         AS pr ON pr."product_id" = oi."product_id"
    GROUP BY
        pr."product_category_name",
        p."payment_type"
),
ranked AS (
    /* for every product category keep the most frequent payment type */
    SELECT
        category_pt,
        "payment_type",
        payment_count,
        ROW_NUMBER() OVER (
            PARTITION BY category_pt
            ORDER BY payment_count DESC, "payment_type"
        ) AS rn
    FROM payment_counts
)
SELECT
    COALESCE(t."product_category_name_english", r.category_pt) AS product_category,
    r."payment_type"                                           AS most_common_payment_type,
    r.payment_count                                            AS number_of_payments
FROM ranked r
LEFT JOIN "product_category_name_translation" t
       ON t."product_category_name" = r.category_pt
WHERE r.rn = 1                      -- keep only the top payment type per category
ORDER BY r.payment_count DESC       -- rank categories by that count
LIMIT 3;