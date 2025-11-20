WITH finished_orders AS (
    -- 1.  Count FINISHED orders per hub for each month
    SELECT
        h.hub_id,
        h.hub_name,
        o.order_created_month   AS month,
        COUNT(*)                AS orders_qty
    FROM orders  o
    JOIN stores  s ON o.store_id = s.store_id
    JOIN hubs    h ON s.hub_id   = h.hub_id
    WHERE o.order_status = 'FINISHED'
    GROUP BY h.hub_id,
             h.hub_name,
             o.order_created_month
),
pivot AS (
    -- 2.  Keep February (2) and March (3) counts side-by-side
    SELECT
        f.hub_id,
        f.hub_name,
        SUM(CASE WHEN f.month = 2 THEN f.orders_qty END) AS feb_orders,
        SUM(CASE WHEN f.month = 3 THEN f.orders_qty END) AS mar_orders
    FROM finished_orders f
    WHERE f.month IN (2,3)
    GROUP BY f.hub_id,
             f.hub_name
)
-- 3.  Select hubs whose March volume is >20% higher than February
SELECT
    hub_id,
    hub_name,
    feb_orders,
    mar_orders,
    ROUND( (mar_orders - feb_orders) * 1.0 / feb_orders , 4) AS percent_increase
FROM pivot
WHERE feb_orders > 0
  AND mar_orders > feb_orders * 1.2;