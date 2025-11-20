WITH daily_counts AS (
    /* 1. Count how many deliveries each driver completed per day */
    SELECT
        d.driver_id,
        DATE(printf('%04d-%02d-%02d',
                     o.order_created_year,
                     o.order_created_month,
                     o.order_created_day)) AS delivery_date,
        COUNT(*) AS deliveries_per_day
    FROM deliveries AS d
    JOIN orders     AS o
          ON o.order_id = d.delivery_order_id
    GROUP BY
        d.driver_id,
        delivery_date
),
driver_averages AS (
    /* 2. Compute the average of those daily totals for every driver */
    SELECT
        driver_id,
        AVG(deliveries_per_day) AS avg_daily_deliveries
    FROM daily_counts
    GROUP BY driver_id
)
/* 3. Return the 5 drivers with the highest average number of daily deliveries */
SELECT
    driver_id,
    ROUND(avg_daily_deliveries, 4) AS average_daily_deliveries
FROM driver_averages
ORDER BY avg_daily_deliveries DESC
LIMIT 5;