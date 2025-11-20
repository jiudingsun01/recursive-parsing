WITH driver_daily AS (
    /* deliveries each driver completed on every calendar day */
    SELECT
        d.driver_id,
        o.order_created_year,
        o.order_created_month,
        o.order_created_day,
        COUNT(*) AS deliveries_on_day
    FROM deliveries  AS d
    JOIN orders      AS o
          ON o.order_id = d.delivery_order_id   -- link delivery to its order
    WHERE d.delivery_status = 'DELIVERED'
    GROUP BY
        d.driver_id,
        o.order_created_year,
        o.order_created_month,
        o.order_created_day
),
driver_stats AS (
    /* aggregate daily info to compute totals and averages */
    SELECT
        driver_id,
        SUM(deliveries_on_day)                       AS total_deliveries,
        COUNT(*)                                     AS active_days,
        1.0 * SUM(deliveries_on_day) / COUNT(*)      AS avg_deliveries_per_day
    FROM driver_daily
    GROUP BY driver_id
)
SELECT
    driver_id,
    total_deliveries,
    active_days,
    avg_deliveries_per_day
FROM driver_stats
ORDER BY avg_deliveries_per_day DESC
LIMIT 5;