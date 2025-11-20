WITH category_orders AS (
    /* distinct pairs of order and its product category */
    SELECT DISTINCT
           ooi.order_id,
           op.product_category_name AS category
    FROM olist_order_items AS ooi
    JOIN olist_products      AS op  ON op.product_id = ooi.product_id
),
category_payment_counts AS (
    /* number of payment records per category & payment type */
    SELECT
           co.category,
           oop.payment_type,
           COUNT(*) AS num_payments
    FROM category_orders       AS co
    JOIN olist_order_payments  AS oop ON oop.order_id = co.order_id
    GROUP BY co.category, oop.payment_type
),
preferred_payment_per_category AS (
    /* keep only the payment type with the highest count in each category */
    SELECT cpc.*
    FROM category_payment_counts AS cpc
    JOIN (
        SELECT
               category,
               MAX(num_payments) AS max_payments
        FROM category_payment_counts
        GROUP BY category
    ) AS mx
      ON mx.category = cpc.category
     AND mx.max_payments = cpc.num_payments
)
SELECT
    ROUND(AVG(num_payments), 4) AS average_preferred_payment_number
FROM preferred_payment_per_category;