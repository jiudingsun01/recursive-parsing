WITH order_categories AS (
    /* every order may be linked to one or more product categories    */
    /* keep one row per (order, category) to avoid item-level duplications */
    SELECT DISTINCT
           oi.order_id,
           pr.product_category_name      AS category
    FROM olist_order_items  AS oi
    JOIN olist_products     AS pr
          ON pr.product_id = oi.product_id
    WHERE pr.product_category_name IS NOT NULL
),
category_payment_counts AS (
    /* number of payment records by category and payment type */
    SELECT
        oc.category,
        op.payment_type,
        COUNT(*)                AS payment_count
    FROM order_categories  AS oc
    JOIN olist_order_payments AS op
          ON op.order_id = oc.order_id
    GROUP BY
        oc.category,
        op.payment_type
),
preferred_payment AS (
    /* identify the most preferred (highest count) payment method per category */
    SELECT
        category,
        payment_type,
        payment_count,
        ROW_NUMBER() OVER (
            PARTITION BY category
            ORDER BY payment_count DESC, payment_type
        ) AS rn
    FROM category_payment_counts
),
top_payment_per_category AS (
    /* keep only the top (preferred) payment method for every category */
    SELECT
        category,
        payment_type,
        payment_count
    FROM preferred_payment
    WHERE rn = 1
)
/* average of the totals of preferred payment counts across categories */
SELECT
    ROUND(AVG(payment_count), 4) AS average_preferred_payment_count
FROM top_payment_per_category;