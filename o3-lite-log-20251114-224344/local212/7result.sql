WITH deliveries_by_day AS (
    SELECT
        d.driver_id,
        printf('%04d-%02d-%02d', 
               o.order_created_year, 
               o.order_created_month, 
               o.order_created_day) AS delivery_date
    FROM deliveries AS d
    JOIN orders     AS o
          ON o."order_id" = d."delivery_order_id"
    WHERE d."delivery_status" = 'DELIVERED'
),
driver_stats AS (
    SELECT
        driver_id,
        COUNT(*)                                        AS total_deliveries,
        COUNT(DISTINCT delivery_date)                   AS active_days,
        1.0 * COUNT(*) / COUNT(DISTINCT delivery_date)  AS avg_daily_deliveries
    FROM deliveries_by_day
    GROUP BY driver_id
)
SELECT
    driver_id,
    total_deliveries,
    active_days,
    avg_daily_deliveries
FROM driver_stats
WHERE active_days > 0
ORDER BY avg_daily_deliveries DESC
LIMIT 5;