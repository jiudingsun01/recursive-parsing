WITH customer_orders AS (
    SELECT 
        o.customer_id,
        o.order_id,
        DATE(o.order_purchase_timestamp) AS purchase_date
    FROM orders o
),
order_payments_sum AS (
    /* total value paid for each order */
    SELECT 
        op.order_id,
        SUM(op.payment_value) AS order_payment
    FROM order_payments op
    GROUP BY op.order_id
),
customer_stats AS (
    /* basic metrics per customer */
    SELECT
        co.customer_id,
        COUNT(DISTINCT co.order_id)                    AS number_of_orders,
        SUM(ops.order_payment)                         AS total_payment,
        MIN(co.purchase_date)                          AS first_purchase,
        MAX(co.purchase_date)                          AS last_purchase
    FROM customer_orders  co
    JOIN order_payments_sum ops ON ops.order_id = co.order_id
    GROUP BY co.customer_id
),
customer_calcs AS (
    /* compute avg payment per order and lifespan in weeks (as requested) */
    SELECT
        customer_id,
        number_of_orders,
        ROUND(total_payment * 1.0 / number_of_orders, 4)            AS avg_payment_per_order,
        CASE 
            WHEN (julianday(last_purchase) - julianday(first_purchase)) < 7
                THEN 1.0
            ELSE ROUND((julianday(last_purchase) - julianday(first_purchase)) / 7.0, 4)
        END                                                        AS lifespan_weeks
    FROM customer_stats
)
SELECT
    customer_id,
    number_of_orders,
    avg_payment_per_order,
    lifespan_weeks
FROM customer_calcs
ORDER BY avg_payment_per_order DESC
LIMIT 3;