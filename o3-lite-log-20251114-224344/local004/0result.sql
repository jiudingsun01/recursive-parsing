WITH order_payment_totals AS (          -- total paid for each order
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_payment_total
    FROM order_payments op
    GROUP BY op.order_id
),
customer_orders AS (                    -- join orders with their total payments
    SELECT
        o.customer_id,
        o.order_id,
        DATE(o.order_purchase_timestamp)               AS purchase_date,
        opt.order_payment_total
    FROM orders o
    JOIN order_payment_totals opt
      ON o.order_id = opt.order_id
),
customer_stats AS (                     -- aggregate per customer
    SELECT
        customer_id,
        COUNT(DISTINCT order_id)                             AS number_of_orders,
        AVG(order_payment_total)                             AS avg_payment_per_order,
        MIN(purchase_date)                                   AS first_purchase_date,
        MAX(purchase_date)                                   AS last_purchase_date,
        (julianday(MAX(purchase_date)) -
         julianday(MIN(purchase_date))) / 7.0               AS raw_weeks
    FROM customer_orders
    GROUP BY customer_id
),
customer_final AS (                     -- apply lifespan rule and rounding
    SELECT
        customer_id,
        number_of_orders,
        ROUND(avg_payment_per_order, 4)                     AS avg_payment_per_order,
        CASE
            WHEN raw_weeks < 1 THEN 1.0
            ELSE ROUND(raw_weeks, 4)
        END                                                 AS customer_lifespan_weeks
    FROM customer_stats
)
SELECT
    customer_id,
    number_of_orders,
    avg_payment_per_order,
    customer_lifespan_weeks
FROM customer_final
ORDER BY avg_payment_per_order DESC
LIMIT 3;