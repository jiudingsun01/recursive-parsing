WITH order_item_category AS (
    /* link each order with the categories of the products bought */
    SELECT DISTINCT oi.order_id,
           p.product_category_name
    FROM olist_order_items          AS oi
    JOIN olist_products             AS p  ON p.product_id = oi.product_id
),
payments_by_category AS (
    /* count how many payment-rows each (category, payment_type) combination has */
    SELECT oic.product_category_name,
           op.payment_type,
           COUNT(*) AS payments_cnt
    FROM order_item_category        AS oic
    JOIN olist_order_payments       AS op ON op.order_id = oic.order_id
    GROUP BY oic.product_category_name,
             op.payment_type
),
main_payment_type AS (
    /* keep only the most common payment type for each category */
    SELECT product_category_name,
           payment_type,
           payments_cnt,
           ROW_NUMBER() OVER (
               PARTITION BY product_category_name
               ORDER BY payments_cnt DESC
           ) AS rn
    FROM payments_by_category
),
top3 AS (
    SELECT product_category_name,
           payment_type,
           payments_cnt
    FROM main_payment_type
    WHERE rn = 1                   -- most used payment type in that category
    ORDER BY payments_cnt DESC      -- categories with the largest such counts
    LIMIT 3
)
SELECT t.product_category_name                  AS product_category,
       t.payment_type                           AS most_common_payment_type,
       t.payments_cnt                           AS number_of_payments
FROM   top3 AS t;