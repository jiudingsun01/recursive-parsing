WITH delivered_orders AS (
    /* all delivered orders */
    SELECT 
        o.order_id,
        o.customer_id
    FROM olist_orders AS o
    WHERE o.order_status = 'delivered'
),
city_aggregates AS (
    /* total payment and order count per customer city */
    SELECT 
        c.customer_city               AS city,
        SUM(p.payment_value)          AS total_payment,
        COUNT(DISTINCT d.order_id)    AS order_count
    FROM delivered_orders AS d
    JOIN olist_customers      AS c ON c.customer_id = d.customer_id
    JOIN olist_order_payments AS p ON p.order_id     = d.order_id
    GROUP BY c.customer_city
),
lowest_five AS (
    /* five cities with the smallest summed payments */
    SELECT *
    FROM city_aggregates
    ORDER BY total_payment ASC
    LIMIT 5
)
SELECT 
    AVG(total_payment) AS avg_total_payment,
    AVG(order_count)   AS avg_order_count
FROM lowest_five;