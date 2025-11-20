WITH items_categories AS (
    /* 1. Get each order together with every (distinct) product category it contains */
    SELECT DISTINCT
           oi.order_id,
           p.product_category_name
    FROM olist_order_items  AS oi
    JOIN olist_products     AS p
      ON oi.product_id = p.product_id
    WHERE p.product_category_name IS NOT NULL
),
payments_by_category AS (
    /* 2. Count how many payment records each (category, payment_type) combination has */
    SELECT
        ic.product_category_name,
        op.payment_type,
        COUNT(*) AS payment_cnt
    FROM items_categories      AS ic
    JOIN olist_order_payments  AS op
      ON ic.order_id = op.order_id
    GROUP BY
        ic.product_category_name,
        op.payment_type
),
preferred_payments AS (
    /* 3. For every category, keep only the payment type with the highest count
          (the most-preferred payment method)                                    */
    SELECT
        product_category_name,
        payment_type,
        payment_cnt,
        ROW_NUMBER() OVER (
            PARTITION BY product_category_name
            ORDER BY payment_cnt DESC
        ) AS rn
    FROM payments_by_category
)
/* 4. Average the counts of those most-preferred payment methods across categories */
SELECT
    ROUND(AVG(payment_cnt), 4) AS avg_most_preferred_payment_count
FROM preferred_payments
WHERE rn = 1;