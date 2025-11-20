WITH category_payment_counts AS (
    /* 1.  How many payment records does every (category , payment_type) pair have? */
    SELECT
        p.product_category_name                               AS product_category,
        op.payment_type                                       AS payment_type,
        COUNT(DISTINCT op.order_id || '-' || op.payment_sequential) 
                                                              AS payment_cnt
    FROM olist_order_items      AS oi
    JOIN olist_products         AS p  ON p.product_id = oi.product_id
    JOIN olist_order_payments   AS op ON op.order_id  = oi.order_id
    GROUP BY p.product_category_name,
             op.payment_type
),
ranked_payments AS (
    /* 2.  For each category keep only the payment_type with the largest number of payments.
            If there is a tie, the alphabetically-first payment_type is kept (ROW_NUMBER breaks the tie). */
    SELECT
        product_category,
        payment_type,
        payment_cnt,
        ROW_NUMBER() OVER (PARTITION BY product_category
                           ORDER BY payment_cnt DESC, payment_type) AS rn
    FROM category_payment_counts
)
SELECT
    product_category  AS product_category_name,
    payment_type      AS most_common_payment_type,
    payment_cnt       AS number_of_payments
FROM ranked_payments
WHERE rn = 1                -- most commonly used payment type in each category
ORDER BY payment_cnt DESC    -- categories whose top payment type is used the most
LIMIT 3;                     -- top three categories