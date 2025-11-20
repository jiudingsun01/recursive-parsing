WITH daily_counts AS (
    SELECT
        d.driver_id,
        /* build a proper date string for each order */
        printf('%04d-%02d-%02d', 
               o.order_created_year, 
               o.order_created_month, 
               o.order_created_day) AS order_date,
        COUNT(*) AS deliveries_per_day
    FROM deliveries AS d
    JOIN orders AS o
        ON o.order_id = d.delivery_order_id
    WHERE d.driver_id IS NOT NULL
    GROUP BY
        d.driver_id,
        order_date
),
avg_daily AS (
    SELECT
        driver_id,
        AVG(deliveries_per_day) AS avg_daily_deliveries
    FROM daily_counts
    GROUP BY driver_id
)
SELECT
    driver_id,
    ROUND(avg_daily_deliveries, 4) AS avg_daily_deliveries
FROM avg_daily
ORDER BY avg_daily_deliveries DESC
LIMIT 5;