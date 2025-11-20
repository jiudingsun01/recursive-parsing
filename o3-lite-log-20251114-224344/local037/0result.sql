WITH category_payment_counts AS (
    /* 1. Count how many times each payment type occurs within every product category */
    SELECT
        COALESCE(t."product_category_name_english", p."product_category_name")       AS category,
        op."payment_type",
        COUNT(*)                                                                     AS payments_count
    FROM "olist_order_items"                oi
    JOIN "olist_products"                   p  ON p."product_id"  = oi."product_id"
    LEFT JOIN "product_category_name_translation" t
         ON t."product_category_name" = p."product_category_name"
    JOIN "olist_order_payments"            op ON op."order_id"    = oi."order_id"
    GROUP BY category, op."payment_type"
),
/* 2. For every category, keep only the payment type with the greatest count */
category_best_payment AS (
    SELECT
        cpc.category,
        cpc.payments_count,
        ROW_NUMBER() OVER (PARTITION BY cpc.category 
                           ORDER BY cpc.payments_count DESC, cpc."payment_type") AS rn
    FROM category_payment_counts cpc
),
/* 3. Filter to that single (most-common) payment type per category */
category_top AS (
    SELECT category, payments_count
    FROM category_best_payment
    WHERE rn = 1
)
/* 4. Return the three categories whose top payment type has the highest usage */
SELECT
    category              AS product_category,
    payments_count        AS number_of_payments
FROM category_top
ORDER BY payments_count DESC
LIMIT 3;