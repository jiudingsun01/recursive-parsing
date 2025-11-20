WITH monthly_counts AS (
    -- finished orders per hub for February and March
    SELECT
        s.hub_id,
        o.order_created_month      AS month_num,
        COUNT(*)                   AS finished_orders
    FROM orders  AS o
    JOIN stores  AS s ON s.store_id = o.store_id
    WHERE o.order_status = 'FINISHED'
      AND o.order_created_month IN (2, 3)          -- February and March
    GROUP BY s.hub_id, o.order_created_month
),
pivot AS (
    -- pivot February and March counts side-by-side
    SELECT
        hub_id,
        SUM(CASE WHEN month_num = 2 THEN finished_orders END) AS feb_orders,
        SUM(CASE WHEN month_num = 3 THEN finished_orders END) AS mar_orders
    FROM monthly_counts
    GROUP BY hub_id
)
SELECT
    h.hub_id,
    h.hub_name,
    p.feb_orders,
    p.mar_orders,
    ROUND( (p.mar_orders - p.feb_orders) * 1.0 / p.feb_orders , 4) AS pct_increase
FROM pivot AS p
JOIN hubs  AS h ON h.hub_id = p.hub_id
WHERE p.feb_orders > 0                     -- avoid division by zero
  AND p.mar_orders > p.feb_orders * 1.2;   -- more than 20% increase