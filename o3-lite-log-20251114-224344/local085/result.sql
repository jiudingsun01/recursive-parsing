WITH per_employee AS (
    SELECT
        "employeeid",
        COUNT(*) AS total_orders,
        SUM(
            CASE
                WHEN "shippeddate" IS NOT NULL
                     AND date("shippeddate") >= date("requireddate") THEN 1
                ELSE 0
            END
        ) AS late_orders
    FROM
        "orders"
    GROUP BY
        "employeeid"
)
SELECT
    "employeeid",
    late_orders,
    ROUND(late_orders * 100.0 / total_orders, 4) AS late_order_percentage
FROM
    per_employee
WHERE
    total_orders > 50
ORDER BY
    late_order_percentage DESC,
    "employeeid"
LIMIT 3;