WITH order_payments_total AS (
    /* total amount paid per order */
    SELECT 
        op.order_id,
        SUM(op.payment_value) AS order_payment
    FROM order_payments AS op
    GROUP BY op.order_id
), customer_stats AS (
    /* calculate required metrics per customer */
    SELECT
        o.customer_id,
        COUNT(DISTINCT o.order_id)                                    AS num_orders,
        AVG(opt.order_payment)                                        AS avg_payment_per_order,
        /* lifespan in weeks (minimum 1.0) */
        CASE
            WHEN ( (julianday(MAX(o.order_purchase_timestamp)) - 
                    julianday(MIN(o.order_purchase_timestamp)) ) / 7.0 ) < 1 
                 THEN 1.0
            ELSE  (julianday(MAX(o.order_purchase_timestamp)) - 
                    julianday(MIN(o.order_purchase_timestamp)) ) / 7.0
        END                                                          AS customer_lifespan_weeks
    FROM orders AS o
    JOIN order_payments_total AS opt
          ON o.order_id = opt.order_id
    GROUP BY o.customer_id
)
SELECT
    customer_id,
    num_orders,
    ROUND(avg_payment_per_order, 4)     AS avg_payment_per_order,
    ROUND(customer_lifespan_weeks, 4)   AS customer_lifespan_weeks
FROM customer_stats
ORDER BY avg_payment_per_order DESC
LIMIT 3;