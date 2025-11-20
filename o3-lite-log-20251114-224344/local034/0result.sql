WITH category_payments AS (
    /* number of payment rows for each combination of product category and payment type */
    SELECT
        p.product_category_name             AS category,
        op.payment_type                     AS payment_type,
        COUNT(*)                            AS payment_count
    FROM olist_order_items      AS oi
    JOIN olist_products         AS p  ON p.product_id  = oi.product_id
    JOIN olist_order_payments   AS op ON op.order_id   = oi.order_id
    GROUP BY p.product_category_name,
             op.payment_type
),
ranked_methods AS (
    /* rank payment types inside each category so we can pick the most preferred one */
    SELECT
        category,
        payment_type,
        payment_count,
        ROW_NUMBER() OVER (PARTITION BY category
                           ORDER BY payment_count DESC, payment_type) AS rn
    FROM category_payments
)
SELECT
    ROUND(AVG(payment_count), 4) AS average_of_total_number_of_payments_using_preferred_method
FROM ranked_methods
WHERE rn = 1;