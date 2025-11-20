WITH delivered AS (
    SELECT 
        order_id,
        strftime('%Y', order_purchase_timestamp) AS year,
        strftime('%m', order_purchase_timestamp) AS month
    FROM olist_orders
    WHERE order_status = 'delivered'
      AND strftime('%Y', order_purchase_timestamp) IN ('2016','2017','2018')
),
year_counts AS (
    SELECT 
        year,
        COUNT(*) AS annual_orders
    FROM delivered
    GROUP BY year
),
min_year AS (
    SELECT year
    FROM year_counts
    ORDER BY annual_orders ASC
    LIMIT 1
),
month_counts AS (
    SELECT 
        month,
        COUNT(*) AS monthly_orders
    FROM delivered
    WHERE year = (SELECT year FROM min_year)
    GROUP BY month
)
SELECT 
    MAX(monthly_orders) AS highest_monthly_orders_volume
FROM month_counts;