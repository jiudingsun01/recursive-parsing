WITH order_category AS (
    /* distinct pairs of orders and the product categories contained in those orders */
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name
    FROM olist_order_items  AS oi
    JOIN olist_products     AS p   ON p.product_id = oi.product_id
    WHERE p.product_category_name IS NOT NULL
),
category_payment_counts AS (
    /* number of payment rows per category and payment type */
    SELECT
           oc.product_category_name,
           pay.payment_type,
           COUNT(*) AS payment_count
    FROM order_category        AS oc
    JOIN olist_order_payments  AS pay ON pay.order_id = oc.order_id
    GROUP BY
           oc.product_category_name,
           pay.payment_type
),
preferred_payment AS (
    /* keep, for each category, only the payment type with the highest count */
    SELECT
           product_category_name,
           payment_type,
           payment_count
    FROM (
        SELECT
               product_category_name,
               payment_type,
               payment_count,
               ROW_NUMBER() OVER (
                   PARTITION BY product_category_name
                   ORDER BY payment_count DESC
               ) AS rn
        FROM category_payment_counts
    )
    WHERE rn = 1
)
/* average of those “most-preferred” payment counts across all categories */
SELECT ROUND(AVG(payment_count * 1.0), 4) AS avg_payment_count_for_preferred_method
FROM preferred_payment;