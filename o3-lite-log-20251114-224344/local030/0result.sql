WITH order_payments_sum AS (
    SELECT
        "order_id",
        SUM("payment_value") AS order_payment_total
    FROM "olist_order_payments"
    GROUP BY "order_id"
),
delivered_orders AS (
    SELECT
        "order_id",
        "customer_id"
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
),
orders_customers AS (
    SELECT
        d."order_id",
        c."customer_city"
    FROM delivered_orders d
    JOIN "olist_customers" c
      ON d."customer_id" = c."customer_id"
),
city_stats AS (
    SELECT
        oc."customer_city"                           AS city,
        SUM(ops.order_payment_total)                AS total_payments,
        COUNT(*)                                     AS delivered_order_count
    FROM orders_customers oc
    JOIN order_payments_sum ops
      ON oc."order_id" = ops."order_id"
    GROUP BY oc."customer_city"
),
five_lowest AS (
    SELECT *
    FROM city_stats
    ORDER BY total_payments ASC
    LIMIT 5
)
SELECT
    ROUND(AVG(total_payments), 4)          AS avg_total_payments,
    ROUND(AVG(delivered_order_count), 4)   AS avg_delivered_order_count
FROM five_lowest;