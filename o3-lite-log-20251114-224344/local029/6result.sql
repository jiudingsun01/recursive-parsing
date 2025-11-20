WITH delivered_orders AS (
    SELECT 
        o.order_id,
        c.customer_unique_id,
        c.customer_city,
        c.customer_state
    FROM olist_orders AS o
    JOIN olist_customers AS c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
order_payments_total AS (
    SELECT 
        op.order_id,
        SUM(op.payment_value) AS total_payment
    FROM olist_order_payments AS op
    GROUP BY op.order_id
),
customer_stats AS (
    SELECT
        d.customer_unique_id,
        COUNT(*) AS delivered_orders_count,
        ROUND(AVG(opt.total_payment), 4) AS average_payment_value,
        MIN(d.customer_city)  AS customer_city,
        MIN(d.customer_state) AS customer_state
    FROM delivered_orders AS d
    LEFT JOIN order_payments_total AS opt
        ON d.order_id = opt.order_id
    GROUP BY d.customer_unique_id
)
SELECT
    customer_unique_id,
    average_payment_value,
    customer_city,
    customer_state
FROM customer_stats
ORDER BY delivered_orders_count DESC, customer_unique_id
LIMIT 3;