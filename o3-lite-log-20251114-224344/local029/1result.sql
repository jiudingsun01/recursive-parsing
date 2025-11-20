WITH payment_total_per_order AS (
    SELECT
        "order_id",
        SUM("payment_value") AS total_payment_value
    FROM "olist_order_payments"
    GROUP BY "order_id"
),
delivered_orders AS (
    SELECT
        o."order_id",
        c."customer_unique_id",
        c."customer_city",
        c."customer_state",
        COALESCE(p.total_payment_value, 0) AS total_payment_value
    FROM "olist_orders"          AS o
    JOIN "olist_customers"       AS c ON o."customer_id" = c."customer_id"
    LEFT JOIN payment_total_per_order AS p ON o."order_id" = p."order_id"
    WHERE o."order_status" = 'delivered'
),
customer_stats AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id)                 AS delivered_orders_count,
        AVG(total_payment_value)                 AS avg_payment_value,
        MIN(customer_city)                       AS customer_city,
        MIN(customer_state)                      AS customer_state
    FROM delivered_orders
    GROUP BY customer_unique_id
)
SELECT
    customer_unique_id,
    ROUND(avg_payment_value, 4) AS average_payment_value,
    customer_city,
    customer_state
FROM customer_stats
ORDER BY delivered_orders_count DESC
LIMIT 3;