WITH delivered_orders AS (
    SELECT 
        o.order_id,
        c.customer_city
    FROM olist_orders o
    JOIN olist_customers c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
payments_per_order AS (
    SELECT 
        order_id,
        SUM(payment_value) AS order_payment
    FROM olist_order_payments
    GROUP BY order_id
),
delivered_orders_payments AS (
    SELECT 
        d.customer_city,
        p.order_payment
    FROM delivered_orders d
    JOIN payments_per_order p
        ON d.order_id = p.order_id
),
city_stats AS (
    SELECT
        customer_city,
        SUM(order_payment) AS total_payment,
        COUNT(*)           AS order_count
    FROM delivered_orders_payments
    GROUP BY customer_city
),
lowest5 AS (
    SELECT 
        total_payment,
        order_count
    FROM city_stats
    ORDER BY total_payment ASC
    LIMIT 5
)
SELECT
    AVG(total_payment) AS avg_total_payment,
    AVG(order_count)   AS avg_order_count
FROM lowest5;