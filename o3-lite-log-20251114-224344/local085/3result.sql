WITH order_counts AS (
    SELECT 
        employeeid,
        COUNT(*) AS total_orders,
        SUM(
            CASE 
                WHEN shippeddate IS NOT NULL 
                     AND requireddate IS NOT NULL 
                     AND DATE(shippeddate) >= DATE(requireddate) 
                THEN 1 
                ELSE 0 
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
        ROUND(late_orders * 100.0 / total_orders, 4) AS late_order_percentage
    FROM order_counts
    WHERE total_orders > 50
)
SELECT 
    employeeid      AS employee_id,
    late_orders,
    late_order_percentage
FROM qualified
ORDER BY late_order_percentage DESC
LIMIT 3;