WITH category_payments AS (
    /* count how many individual payments (installments) each payment method
       has within every product category                                   */
    SELECT
        p."product_category_name"                      AS category,
        op."payment_type",
        COUNT(DISTINCT op."order_id" || '-' || op."payment_sequential") 
                                                      AS payment_cnt
    FROM "olist_order_items"        oi
    JOIN "olist_products"           p   ON p."product_id" = oi."product_id"
    JOIN "olist_order_payments"     op  ON op."order_id" = oi."order_id"
    GROUP BY
        p."product_category_name",
        op."payment_type"
),

category_most_preferred AS (
    /* keep, for each category, the payment method that occurs most often */
    SELECT
        cp.category,
        MAX(cp.payment_cnt) AS preferred_payment_cnt
    FROM category_payments cp
    GROUP BY
        cp.category
)

SELECT
    ROUND(AVG(preferred_payment_cnt), 4) AS avg_payments_most_preferred
FROM category_most_preferred;