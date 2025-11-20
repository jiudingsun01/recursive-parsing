WITH per_employee AS (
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
filtered AS (
    SELECT
        employeeid,
        late_orders,
        total_orders,
        late_orders * 100.0 / total_orders AS late_pct
    FROM per_employee
    WHERE total_orders > 50
)
SELECT
    employeeid            AS employee_id,
    late_orders,
    ROUND(late_pct, 4)    AS late_order_percentage
FROM filtered
ORDER BY late_order_percentage DESC, employee_id
LIMIT 3;