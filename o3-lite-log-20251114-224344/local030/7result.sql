WITH city_stats AS (
    SELECT
        c.customer_city                          AS city,
        SUM(p.payment_value)                     AS total_payments,
        COUNT(DISTINCT o.order_id)               AS order_count
    FROM
        olist_orders           o
        JOIN olist_order_payments p ON p.order_id = o.order_id
        JOIN olist_customers      c ON c.customer_id = o.customer_id
    WHERE
        o.order_status = 'delivered'
    GROUP BY
        c.customer_city
),
bottom_five AS (
    SELECT
        total_payments,
        order_count
    FROM
        city_stats
    ORDER BY
        total_payments ASC
    LIMIT 5
)
SELECT
    ROUND(AVG(total_payments), 4) AS avg_total_payments,
    ROUND(AVG(order_count), 4)    AS avg_order_count
FROM
    bottom_five;