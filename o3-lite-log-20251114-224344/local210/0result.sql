WITH finished_orders AS (
    /* 1. Keep only FINISHED orders and attach the hub information              */
    SELECT 
        s.hub_id,
        o.order_created_year  AS yr,
        o.order_created_month AS mo
    FROM orders  o
    JOIN stores  s ON s.store_id = o.store_id
    WHERE o.order_status = 'FINISHED'
),
monthly_counts AS (
    /* 2. Count finished orders per hub, year and month                         */
    SELECT
        hub_id,
        yr,
        mo,
        COUNT(*) AS finished_qty
    FROM finished_orders
    GROUP BY hub_id, yr, mo
),
feb_vs_mar AS (
    /* 3. Put February and March side-by-side for the same hub & year           */
    SELECT
        f.hub_id,
        f.yr,
        f.finished_qty AS feb_qty,
        m.finished_qty AS mar_qty
    FROM monthly_counts f
    JOIN monthly_counts m
      ON m.hub_id = f.hub_id
     AND m.yr     = f.yr
    WHERE f.mo = 2        -- February
      AND m.mo = 3        -- March
)
SELECT DISTINCT
       h.hub_id,
       h.hub_name
FROM   feb_vs_mar AS c
JOIN   hubs h ON h.hub_id = c.hub_id
/* 4. Keep hubs whose March finished orders grew more than 20% vs February     */
WHERE  c.feb_qty > 0
  AND  (c.mar_qty - c.feb_qty) * 1.0 / c.feb_qty > 0.20
ORDER BY h.hub_id;