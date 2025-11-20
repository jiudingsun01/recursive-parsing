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
payment_per_order AS (
    SELECT 
        order_id,
        SUM(payment_value) AS total_payment
    FROM olist_order_payments
    GROUP BY order_id
),
customer_stats AS (
    SELECT
        d.customer_unique_id,
        COUNT(*)                        AS delivered_order_count,
        AVG(p.total_payment)            AS avg_payment_value,
        MAX(d.customer_city)            AS customer_city,
        MAX(d.customer_state)           AS customer_state
    FROM delivered_orders AS d
    LEFT JOIN payment_per_order AS p
        ON d.order_id = p.order_id
    GROUP BY d.customer_unique_id
)
SELECT
    customer_unique_id,
    delivered_order_count,
    ROUND(avg_payment_value, 4) AS avg_payment_value,
    customer_city,
    customer_state
FROM customer_stats
ORDER BY delivered_order_count DESC, customer_unique_id
LIMIT 3;