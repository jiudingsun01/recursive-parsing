WITH monthly_finished AS (
    SELECT
        s.hub_id,
        o.order_created_month AS month,
        COUNT(*) AS finished_qty
    FROM orders o
    JOIN stores s      ON s.store_id = o.store_id
    WHERE 
        o.order_status = 'FINISHED'              -- consider only finished orders
        AND o.order_created_month IN (2, 3)      -- February (2) and March (3)
    GROUP BY
        s.hub_id,
        o.order_created_month
),
pivot AS (
    SELECT
        hub_id,
        SUM(CASE WHEN month = 2 THEN finished_qty ELSE 0 END) AS feb_orders,
        SUM(CASE WHEN month = 3 THEN finished_qty ELSE 0 END) AS mar_orders
    FROM monthly_finished
    GROUP BY hub_id
)
SELECT
    h.hub_id,
    h.hub_name,
    p.feb_orders,
    p.mar_orders,
    ROUND( (p.mar_orders - p.feb_orders) * 1.0 / p.feb_orders , 4) AS pct_increase
FROM pivot p
JOIN hubs h ON h.hub_id = p.hub_id
WHERE 
    p.feb_orders > 0                                 -- avoid division by zero
    AND p.mar_orders > p.feb_orders * 1.20           -- more than 20% increase
ORDER BY pct_increase DESC;