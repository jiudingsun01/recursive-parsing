WITH delivered_orders AS (
    SELECT
        o.order_id,
        o.customer_id
    FROM olist_orders AS o
    WHERE o.order_status = 'delivered'
),
city_aggregates AS (
    SELECT
        c.customer_city           AS city,
        SUM(p.payment_value)      AS total_payment,
        COUNT(DISTINCT d.order_id) AS total_orders
    FROM delivered_orders AS d
    JOIN olist_order_payments AS p
        ON d.order_id = p.order_id
    JOIN olist_customers AS c
        ON d.customer_id = c.customer_id
    GROUP BY c.customer_city
),
five_lowest AS (
    SELECT
        city,
        total_payment,
        total_orders
    FROM city_aggregates
    ORDER BY total_payment ASC
    LIMIT 5
)
SELECT
    ROUND(AVG(total_payment), 4) AS avg_total_payment,
    ROUND(AVG(total_orders), 4)  AS avg_total_orders
FROM five_lowest;