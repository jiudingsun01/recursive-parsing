WITH daily_deliveries AS (
    /* 1. Count how many deliveries each driver completes per day */
    SELECT
        d.driver_id,
        DATE(o.order_moment_delivered) AS delivery_date,
        COUNT(*)                      AS deliveries_in_day
    FROM deliveries AS d
    JOIN orders      AS o
          ON o.delivery_order_id = d.delivery_order_id
    WHERE d.delivery_status = 'DELIVERED'
      AND o.order_moment_delivered IS NOT NULL
    GROUP BY
        d.driver_id,
        DATE(o.order_moment_delivered)
),
avg_daily AS (
    /* 2. For every driver take the average of those daily counts */
    SELECT
        driver_id,
        AVG(deliveries_in_day) AS avg_daily_deliveries
    FROM daily_deliveries
    GROUP BY driver_id
)
SELECT
    a.driver_id,
    ROUND(a.avg_daily_deliveries, 4) AS avg_daily_deliveries
FROM avg_daily AS a
ORDER BY
    a.avg_daily_deliveries DESC
LIMIT 5;