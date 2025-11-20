-- Average daily number of deliveries per driver and top 5 drivers
WITH daily_driver_deliveries AS (
    SELECT
        d.driver_id,
        DATE(o.order_moment_created) AS delivery_date,
        COUNT(*) AS deliveries_count
    FROM deliveries d
    JOIN orders o
        ON o.order_id = d.delivery_order_id
    WHERE d.delivery_status = 'DELIVERED'      -- consider only completed deliveries
          AND o.order_moment_created IS NOT NULL
    GROUP BY
        d.driver_id,
        DATE(o.order_moment_created)
),
avg_deliveries AS (
    SELECT
        driver_id,
        AVG(deliveries_count) AS avg_daily_deliveries
    FROM daily_driver_deliveries
    GROUP BY driver_id
)
SELECT
    driver_id,
    ROUND(avg_daily_deliveries, 4) AS avg_daily_deliveries
FROM avg_deliveries
ORDER BY avg_daily_deliveries DESC
LIMIT 5;