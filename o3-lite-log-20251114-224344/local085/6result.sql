WITH order_stats AS (
    SELECT
        employeeid,
        COUNT(*) AS total_orders,
        SUM(
            CASE
                WHEN shippeddate IS NOT NULL
                     AND requireddate IS NOT NULL
                     AND julianday(shippeddate) >= julianday(requireddate)
                THEN 1 ELSE 0
            END
        ) AS late_orders
    FROM orders
    GROUP BY employeeid
),
qualified AS (
    SELECT
        employeeid,
        late_orders,
        total_orders,
        ROUND(CAST(late_orders AS FLOAT) * 100.0 / total_orders, 4) AS late_percentage
    FROM order_stats
    WHERE total_orders > 50
)
SELECT
    employeeid,
    late_orders,
    late_percentage
FROM qualified
ORDER BY late_percentage DESC
LIMIT 3;