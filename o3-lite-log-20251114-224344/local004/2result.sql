WITH order_totals AS (
    /* total amount paid for each order */
    SELECT 
        op.order_id,
        SUM(op.payment_value) AS order_payment
    FROM order_payments op
    GROUP BY op.order_id
),
customer_orders AS (
    /* every order together with its customer and total paid */
    SELECT 
        o.customer_id,
        ot.order_payment,
        o.order_purchase_timestamp
    FROM orders o
    JOIN order_totals ot ON ot.order_id = o.order_id
),
customer_metrics AS (
    /* number of orders, average payment per order and raw days-difference */
    SELECT
        customer_id,
        COUNT(*)                            AS num_orders,
        AVG(order_payment)                  AS avg_payment_per_order,
        (JULIANDAY(MAX(order_purchase_timestamp)) -
         JULIANDAY(MIN(order_purchase_timestamp))) AS days_diff
    FROM customer_orders
    GROUP BY customer_id
),
customer_lifespan AS (
    /* convert days to weeks, with minimum of 1 week */
    SELECT
        customer_id,
        num_orders,
        avg_payment_per_order,
        CASE
            WHEN (days_diff / 7.0) < 1.0 THEN 1.0
            ELSE (days_diff / 7.0)
        END AS lifespan_weeks
    FROM customer_metrics
)
SELECT
    customer_id,
    num_orders,
    ROUND(avg_payment_per_order, 4) AS avg_payment_per_order,
    ROUND(lifespan_weeks, 4)        AS lifespan_weeks
FROM customer_lifespan
ORDER BY avg_payment_per_order DESC
LIMIT 3;