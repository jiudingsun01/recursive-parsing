WITH categories_per_order AS (
    -- every (order, product category) pair appearing in the data
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name      AS category
    FROM   olist_order_items  oi
           JOIN olist_products p
             ON p.product_id = oi.product_id
),
cat_payments AS (
    -- add the payment method that was used for each (order, category) pair
    SELECT
           cpo.category,
           op.payment_type
    FROM   olist_order_payments op
           JOIN categories_per_order cpo
             ON cpo.order_id = op.order_id
),
payment_counts AS (
    -- number of payments of every method inside each category
    SELECT
           category,
           payment_type,
           COUNT(*) AS payment_cnt
    FROM   cat_payments
    GROUP  BY category, payment_type
),
preferred_counts AS (
    -- keep only the most-preferred (highest-count) payment method per category
    SELECT category,
           payment_cnt
    FROM   (
           SELECT
                  category,
                  payment_type,
                  payment_cnt,
                  ROW_NUMBER() OVER (PARTITION BY category
                                     ORDER BY payment_cnt DESC, payment_type) AS rn
           FROM   payment_counts
           )
    WHERE  rn = 1
)
SELECT ROUND(AVG(payment_cnt), 4) AS avg_payments
FROM   preferred_counts;