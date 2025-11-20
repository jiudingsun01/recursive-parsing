WITH order_payments_sum AS (      -- total payment per order
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_payment_value
    FROM order_payments AS op
    GROUP BY op.order_id
),
orders_with_payment AS (          -- add customer and purchase timestamp
    SELECT
        o.customer_id,
        o.order_id,
        o.order_purchase_timestamp,
        ops.order_payment_value
    FROM orders                AS o
    JOIN order_payments_sum    AS ops ON ops.order_id = o.order_id
),
customer_stats AS (               -- stats for every customer
    SELECT
        customer_id,
        COUNT(order_id)                                    AS num_orders,
        SUM(order_payment_value) * 1.0 / COUNT(order_id)   AS avg_payment_per_order,
        CASE
            WHEN (julianday(MAX(order_purchase_timestamp)) 
                -  julianday(MIN(order_purchase_timestamp))) < 7
            THEN 1.0
            ELSE (julianday(MAX(order_purchase_timestamp)) 
                -  julianday(MIN(order_purchase_timestamp))) / 7.0
        END                                               AS customer_lifespan_weeks
    FROM orders_with_payment
    GROUP BY customer_id
)
SELECT
    customer_id,
    num_orders,
    ROUND(avg_payment_per_order, 4)  AS avg_payment_per_order,
    ROUND(customer_lifespan_weeks,4) AS customer_lifespan_weeks
FROM customer_stats
ORDER BY avg_payment_per_order DESC
LIMIT 3;