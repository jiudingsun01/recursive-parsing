WITH delivered_orders AS (
    SELECT 
        o.order_id,
        o.customer_id
    FROM olist_orders AS o
    WHERE o.order_status = 'delivered'
),
order_payments AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_payment_total
    FROM olist_order_payments AS op
    GROUP BY op.order_id
),
customer_orders AS (
    SELECT
        d.order_id,
        c.customer_unique_id,
        c.customer_city,
        c.customer_state
    FROM delivered_orders AS d
    JOIN olist_customers AS c
      ON d.customer_id = c.customer_id
),
customer_order_payments AS (
    SELECT
        co.customer_unique_id,
        co.customer_city,
        co.customer_state,
        op.order_payment_total
    FROM customer_orders AS co
    JOIN order_payments AS op
      ON co.order_id = op.order_id
),
customer_aggregates AS (
    SELECT
        customer_unique_id,
        MAX(customer_city)  AS customer_city,
        MAX(customer_state) AS customer_state,
        COUNT(*)            AS delivered_order_count,
        AVG(order_payment_total) AS avg_payment_value
    FROM customer_order_payments
    GROUP BY customer_unique_id
)
SELECT
    customer_unique_id,
    ROUND(avg_payment_value, 4) AS avg_payment_value,
    customer_city,
    customer_state
FROM customer_aggregates
ORDER BY delivered_order_count DESC
LIMIT 3;