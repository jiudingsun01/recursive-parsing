WITH city_payments AS (
    SELECT
        c.customer_city                                AS city,
        SUM(p.payment_value)                           AS total_payments,
        COUNT(DISTINCT o.order_id)                     AS delivered_orders
    FROM olist_orders            AS o
    JOIN olist_customers         AS c ON o.customer_id = c.customer_id
    JOIN olist_order_payments    AS p ON o.order_id    = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_city
),
bottom_five AS (
    SELECT
        city,
        total_payments,
        delivered_orders
    FROM city_payments
    ORDER BY total_payments ASC
    LIMIT 5
)
SELECT
    ROUND(AVG(total_payments), 4)     AS avg_total_payments,
    ROUND(AVG(delivered_orders), 4)   AS avg_total_delivered_orders
FROM bottom_five;