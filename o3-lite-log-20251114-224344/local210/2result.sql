WITH finished_orders AS (
    SELECT
        h.hub_id,
        h.hub_name,
        o.order_created_year  AS yr,
        o.order_created_month AS mnth
    FROM orders  o
    JOIN stores  s ON o.store_id = s.store_id
    JOIN hubs    h ON s.hub_id  = h.hub_id
    WHERE o.order_status = 'FINISHED'
),
monthly_totals AS (
    SELECT
        hub_id,
        hub_name,
        yr,
        SUM(CASE WHEN mnth = 2 THEN 1 ELSE 0 END) AS feb_orders,
        SUM(CASE WHEN mnth = 3 THEN 1 ELSE 0 END) AS mar_orders
    FROM finished_orders
    GROUP BY hub_id, hub_name, yr
)
SELECT DISTINCT
       hub_name
FROM monthly_totals
WHERE feb_orders > 0
  AND mar_orders > feb_orders
  AND (CAST(mar_orders AS REAL) - feb_orders) / feb_orders > 0.20;