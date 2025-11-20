WITH finished_orders AS (
    /* 1. Keep only finished orders and link each order to its hub */
    SELECT
        s.hub_id,
        o.order_created_year  AS yr,
        o.order_created_month AS mnth
    FROM orders  o
    JOIN stores  s ON s.store_id = o.store_id
    WHERE o.order_status = 'FINISHED'
),
monthly_hub_counts AS (
    /* 2. Count finished orders per hub for February and March */
    SELECT
        hub_id,
        yr,
        mnth,
        COUNT(*) AS orders_cnt
    FROM finished_orders
    WHERE mnth IN (2, 3)              -- February (2) and March (3)
    GROUP BY hub_id, yr, mnth
),
pivot_feb_mar AS (
    /* 3. Put February and March counts side-by-side for each hub & year */
    SELECT
        hub_id,
        yr,
        SUM(CASE WHEN mnth = 2 THEN orders_cnt ELSE 0 END) AS feb_cnt,
        SUM(CASE WHEN mnth = 3 THEN orders_cnt ELSE 0 END) AS mar_cnt
    FROM monthly_hub_counts
    GROUP BY hub_id, yr
)
/* 4. Return hubs whose March total is at least 20 % higher than February */
SELECT
    h.hub_id,
    h.hub_name,
    pfm.feb_cnt,
    pfm.mar_cnt
FROM pivot_feb_mar pfm
JOIN hubs h ON h.hub_id = pfm.hub_id
WHERE pfm.feb_cnt > 0                      -- avoid division by zero
  AND pfm.mar_cnt >= pfm.feb_cnt * 1.20;   -- ≥ 20 % increase