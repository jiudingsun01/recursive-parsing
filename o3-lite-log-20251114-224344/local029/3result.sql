WITH delivered_orders AS (
    /* 1. All delivered orders with their customer_unique_id */
    SELECT 
        o.order_id,
        c.customer_unique_id
    FROM olist_orders  AS o
    JOIN olist_customers AS c
          ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
order_payments_sum AS (
    /* 2. Total payment value per order */
    SELECT 
        order_id,
        SUM(payment_value) AS total_payment
    FROM olist_order_payments
    GROUP BY order_id
),
customer_stats AS (
    /* 3.  Delivered-order count and average payment per customer_unique_id */
    SELECT
        d.customer_unique_id,
        COUNT(*)                       AS delivered_order_cnt,
        AVG(p.total_payment)           AS avg_payment_value
    FROM delivered_orders d
    LEFT JOIN order_payments_sum p
           ON d.order_id = p.order_id
    GROUP BY d.customer_unique_id
),
top_customers AS (
    /* 4.  Identify top three customers by delivered order count */
    SELECT 
        customer_unique_id,
        delivered_order_cnt,
        avg_payment_value
    FROM customer_stats
    ORDER BY delivered_order_cnt DESC
    LIMIT 3
)
SELECT
    t.customer_unique_id,
    ROUND(t.avg_payment_value, 4)         AS average_payment_value,
    MIN(c.customer_city)  AS customer_city,
    MIN(c.customer_state) AS customer_state
FROM top_customers t
JOIN olist_customers c
      ON t.customer_unique_id = c.customer_unique_id
GROUP BY
    t.customer_unique_id,
    t.avg_payment_value,
    t.delivered_order_cnt
ORDER BY
    t.delivered_order_cnt DESC;