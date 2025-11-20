SELECT
    employeeid AS employee_id,
    late_orders,
    ROUND(late_orders * 100.0 / total_orders, 4) AS late_order_percentage
FROM (
    SELECT
        employeeid,
        COUNT(*) AS total_orders,
        SUM(
            CASE
                WHEN shippeddate IS NOT NULL
                     AND requireddate IS NOT NULL
                     AND shippeddate >= requireddate
                THEN 1 ELSE 0
            END
        ) AS late_orders
    FROM orders
    GROUP BY employeeid
    HAVING total_orders > 50
) AS stats
ORDER BY late_order_percentage DESC
LIMIT 3;