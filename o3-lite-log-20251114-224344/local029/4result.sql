WITH delivered_orders AS (
    SELECT
        o.order_id,
        o.customer_id
    FROM
        olist_orders AS o
    WHERE
        o.order_status = 'delivered'
),
order_payments_total AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS total_payment
    FROM
        olist_order_payments AS op
    GROUP BY
        op.order_id
),
customer_stats AS (
    SELECT
        c.customer_unique_id,
        c.customer_city,
        c.customer_state,
        COUNT(DISTINCT d.order_id)              AS delivered_orders_count,
        AVG(opt.total_payment)                  AS avg_payment_value
    FROM
        delivered_orders AS d
        JOIN olist_customers AS c
              ON c.customer_id = d.customer_id
        LEFT JOIN order_payments_total AS opt
              ON opt.order_id = d.order_id
    GROUP BY
        c.customer_unique_id,
        c.customer_city,
        c.customer_state
)
SELECT
    customer_unique_id,
    ROUND(avg_payment_value, 4) AS avg_payment_value,
    customer_city,
    customer_state
FROM
    customer_stats
ORDER BY
    delivered_orders_count DESC
LIMIT 3;