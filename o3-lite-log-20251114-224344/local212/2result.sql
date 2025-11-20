WITH delivered AS (
    /* 1. keep only delivered orders and bring the delivery date components */
    SELECT
        d.driver_id,
        o.order_created_year  AS yr,
        o.order_created_month AS mo,
        o.order_created_day   AS dy
    FROM deliveries d
    JOIN orders     o
          ON o.delivery_order_id = d.delivery_order_id
    WHERE d.delivery_status = 'DELIVERED'
),
driver_daily AS (
    /* 2. number of deliveries each driver completed per calendar day */
    SELECT
        driver_id,
        date(yr || '-' || printf('%02d', mo) || '-' || printf('%02d', dy)) AS delivery_date,
        COUNT(*) AS deliveries_in_day
    FROM delivered
    GROUP BY driver_id, delivery_date
),
driver_avg AS (
    /* 3. average daily deliveries for every driver */
    SELECT
        driver_id,
        AVG(deliveries_in_day) AS avg_daily_deliveries
    FROM driver_daily
    GROUP BY driver_id
)
SELECT
    driver_id,
    ROUND(avg_daily_deliveries, 4) AS avg_daily_deliveries
FROM driver_avg
ORDER BY avg_daily_deliveries DESC
LIMIT 5;