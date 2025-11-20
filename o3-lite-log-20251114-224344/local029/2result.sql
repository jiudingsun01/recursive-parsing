WITH delivered_orders AS (
    SELECT
        o.order_id,
        o.customer_id
    FROM olist_orders AS o
    WHERE o.order_status = 'delivered'
),
order_totals AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS total_payment
    FROM olist_order_payments AS op
    GROUP BY op.order_id
),
delivered_data AS (
    SELECT
        d.order_id,
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        ot.total_payment
    FROM delivered_orders AS d
    JOIN olist_customers AS c
         ON c.customer_id = d.customer_id
    LEFT JOIN order_totals AS ot
         ON ot.order_id = d.order_id
),
customer_stats AS (
    SELECT
        customer_unique_id,
        COUNT(order_id)                    AS delivered_order_count,
        ROUND(AVG(total_payment), 4)       AS avg_payment_value,
        MIN(customer_city)                 AS city,
        MIN(customer_state)                AS state
    FROM delivered_data
    GROUP BY customer_unique_id
)
SELECT
    customer_unique_id,
    avg_payment_value,
    city,
    state
FROM customer_stats
ORDER BY delivered_order_count DESC, customer_unique_id
LIMIT 3;