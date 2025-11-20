WITH driver_daily_deliveries AS (
    SELECT
        dl."driver_id",
        DATE(ord."order_moment_created") AS delivery_date,
        COUNT(*) AS deliveries_per_day
    FROM deliveries  AS dl
    JOIN orders      AS ord
          ON ord."delivery_order_id" = dl."delivery_order_id"
    WHERE ord."order_moment_created" IS NOT NULL
    GROUP BY
        dl."driver_id",
        DATE(ord."order_moment_created")
),
driver_avg AS (
    SELECT
        driver_id,
        AVG(deliveries_per_day) AS avg_daily_deliveries
    FROM driver_daily_deliveries
    GROUP BY driver_id
)
SELECT
    driver_id,
    ROUND(avg_daily_deliveries, 4) AS avg_daily_deliveries
FROM driver_avg
ORDER BY avg_daily_deliveries DESC
LIMIT 5;