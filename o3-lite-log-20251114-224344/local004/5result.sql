WITH order_payments_total AS (
    /* total amount paid for each order */
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_payment
    FROM order_payments op
    GROUP BY op.order_id
),
customer_orders AS (
    /* join orders with the total payment of each order */
    SELECT
        o.customer_id,
        o.order_id,
        o.order_purchase_timestamp,
        opt.order_payment
    FROM orders o
    JOIN order_payments_total opt
          ON opt.order_id = o.order_id
),
customer_metrics AS (
    /* calculate metrics per customer */
    SELECT
        customer_id,
        COUNT(DISTINCT order_id)                     AS num_orders,
        AVG(order_payment)                           AS avg_payment_per_order,
        CASE
            WHEN ((julianday(MAX(order_purchase_timestamp)) -
                   julianday(MIN(order_purchase_timestamp)))/7.0) < 1
            THEN 1.0
            ELSE ((julianday(MAX(order_purchase_timestamp)) -
                    julianday(MIN(order_purchase_timestamp)))/7.0)
        END                                          AS lifespan_weeks
    FROM customer_orders
    GROUP BY customer_id
)
SELECT
    customer_id,
    num_orders,
    ROUND(avg_payment_per_order, 4) AS avg_payment_per_order,
    ROUND(lifespan_weeks, 4)       AS lifespan_weeks
FROM customer_metrics
ORDER BY avg_payment_per_order DESC
LIMIT 3;