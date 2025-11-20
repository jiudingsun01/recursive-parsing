WITH delivered_orders AS (
    SELECT
        order_id,
        customer_id
    FROM olist_orders
    WHERE order_status = 'delivered'
),
order_payments_total AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment_value
    FROM olist_order_payments
    GROUP BY order_id
),
orders_with_payment AS (
    SELECT
        d.order_id,
        d.customer_id,
        p.total_payment_value
    FROM delivered_orders AS d
    LEFT JOIN order_payments_total AS p
        ON d.order_id = p.order_id
),
customer_stats AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id)                         AS delivered_order_count,
        AVG(o.total_payment_value)                AS avg_payment_value,
        MIN(c.customer_city)                      AS customer_city,
        MIN(c.customer_state)                     AS customer_state
    FROM orders_with_payment AS o
    JOIN olist_customers AS c
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    delivered_order_count,
    ROUND(avg_payment_value, 4) AS avg_payment_value,
    customer_city,
    customer_state
FROM customer_stats
ORDER BY delivered_order_count DESC
LIMIT 3;