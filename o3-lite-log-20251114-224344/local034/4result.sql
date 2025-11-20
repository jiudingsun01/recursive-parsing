WITH order_categories AS (
    /* 1.  Find every distinct order–category combination */
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name AS category
    FROM olist_order_items AS oi
    JOIN olist_products     AS p  ON p.product_id = oi.product_id
),
category_payments AS (
    /* 2.  Attach each payment row to the categories present in its order
           and count payments per (category, payment_type)                */
    SELECT
           oc.category,
           op.payment_type,
           COUNT(*) AS payment_count                -- total payment rows
    FROM order_categories      AS oc
    JOIN olist_order_payments  AS op ON op.order_id = oc.order_id
    GROUP BY oc.category, op.payment_type
),
preferred_payment_counts AS (
    /* 3.  For every category, keep only the payment method
           with the highest number of payments              */
    SELECT
           category,
           MAX(payment_count) AS most_preferred_payment_total
    FROM category_payments
    GROUP BY category
)
/* 4.  Average those maxima across all categories */
SELECT
    ROUND(AVG(most_preferred_payment_total), 4) AS average_most_preferred_payment_total
FROM preferred_payment_counts;