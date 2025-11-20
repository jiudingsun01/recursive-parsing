WITH order_totals AS (
    SELECT 
        order_id, 
        SUM(payment_value) AS order_payment_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    o.customer_id,
    COUNT(*) AS number_of_orders,
    ROUND(AVG(ot.order_payment_total), 4) AS average_payment_per_order,
    ROUND(
        CASE 
            WHEN (julianday(MAX(o.order_purchase_timestamp)) - julianday(MIN(o.order_purchase_timestamp))) < 7 
            THEN 1.0
            ELSE (julianday(MAX(o.order_purchase_timestamp)) - julianday(MIN(o.order_purchase_timestamp))) / 7.0
        END,
    4) AS customer_lifespan_weeks
FROM orders o
JOIN order_totals ot
  ON o.order_id = ot.order_id
GROUP BY o.customer_id
ORDER BY average_payment_per_order DESC
LIMIT 3;