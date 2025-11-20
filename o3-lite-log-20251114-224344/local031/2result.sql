WITH delivered AS (
    SELECT 
        strftime('%Y', order_purchase_timestamp) AS year,
        strftime('%m', order_purchase_timestamp) AS month
    FROM olist_orders
    WHERE order_status = 'delivered'
),
year_counts AS (
    SELECT 
        year, 
        COUNT(*) AS annual_delivered
    FROM delivered
    WHERE year IN ('2016', '2017', '2018')
    GROUP BY year
),
lowest_year AS (
    SELECT year
    FROM year_counts
    ORDER BY annual_delivered ASC
    LIMIT 1
),
month_counts AS (
    SELECT 
        month, 
        COUNT(*) AS monthly_delivered
    FROM delivered
    WHERE year = (SELECT year FROM lowest_year)
    GROUP BY month
)
SELECT 
    MAX(monthly_delivered) AS highest_monthly_delivered
FROM month_counts;