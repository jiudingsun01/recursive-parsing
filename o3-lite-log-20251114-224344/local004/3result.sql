WITH order_payments_per_order AS (
    /* 1.  Get, for every order, its customer, purchase date and total amount paid */
    SELECT  o.customer_id,
            o.order_id,
            DATE(o.order_purchase_timestamp)       AS order_date,
            SUM(op.payment_value)                  AS order_total_payment
    FROM    orders          AS o
    JOIN    order_payments  AS op   ON op.order_id = o.order_id
    GROUP BY o.order_id
),
customer_level AS (
    /* 2.  Compute metrics at customer level */
    SELECT  customer_id,
            COUNT(order_id)                                            AS num_orders,
            AVG(order_total_payment)                                   AS avg_payment_per_order,
            CASE
                WHEN (julianday(MAX(order_date)) - julianday(MIN(order_date))) < 7
                     THEN 1.0
                ELSE (julianday(MAX(order_date)) - julianday(MIN(order_date))) / 7.0
            END                                                        AS lifespan_weeks
    FROM    order_payments_per_order
    GROUP BY customer_id
)
SELECT  customer_id,
        num_orders,
        ROUND(avg_payment_per_order, 4) AS avg_payment_per_order,
        ROUND(lifespan_weeks, 4)        AS customer_lifespan_weeks
FROM    customer_level
ORDER BY avg_payment_per_order DESC
LIMIT 3;