WITH order_category AS (
    /* 1.  Each order linked to the product categories it contains
          (one row per order ‑ category pair).                                   */
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name
    FROM   olist_order_items  AS oi
    JOIN   olist_products     AS p  ON p.product_id = oi.product_id
),

category_payment_counts AS (
    /* 2.  Count how many payment records each (category , payment_type) has.    */
    SELECT
           oc.product_category_name,
           op.payment_type,
           COUNT(*) AS payments_count
    FROM   order_category        AS oc
    JOIN   olist_order_payments  AS op ON op.order_id = oc.order_id
    GROUP  BY oc.product_category_name,
             op.payment_type
),

category_top_payment AS (
    /* 3.  Keep, for every category, the payment type with the largest count.    */
    SELECT
           product_category_name,
           payment_type,
           payments_count,
           ROW_NUMBER() OVER (
               PARTITION BY product_category_name
               ORDER BY payments_count DESC
           ) AS rn
    FROM   category_payment_counts
)

SELECT
       COALESCE(t.product_category_name_english,
                ctp.product_category_name)  AS product_category,
       ctp.payment_type                     AS most_common_payment_type,
       ctp.payments_count                   AS number_of_payments
FROM   category_top_payment AS ctp
LEFT   JOIN product_category_name_translation AS t
       ON t.product_category_name = ctp.product_category_name
WHERE  ctp.rn = 1                    -- only the most common payment type per category
ORDER  BY ctp.payments_count DESC    -- highest numbers first
LIMIT  3;                            -- top-3 categories