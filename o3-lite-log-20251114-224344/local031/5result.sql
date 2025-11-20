WITH delivered AS (
    SELECT
        order_id,
        strftime('%Y', order_purchase_timestamp) AS order_year,
        strftime('%m', order_purchase_timestamp) AS order_month
    FROM olist_orders
    WHERE order_status = 'delivered'
      AND strftime('%Y', order_purchase_timestamp) IN ('2016','2017','2018')
),
annual_counts AS (
    SELECT
        order_year,
        COUNT(*) AS annual_volume
    FROM delivered
    GROUP BY order_year
),
min_year AS (
    SELECT order_year
    FROM annual_counts
    ORDER BY annual_volume ASC, order_year
    LIMIT 1
),
monthly_counts AS (
    SELECT
        order_year,
        order_month,
        COUNT(*) AS monthly_volume
    FROM delivered
    GROUP BY order_year, order_month
)
SELECT
    MAX(monthly_volume) AS highest_monthly_delivered_orders_volume
FROM monthly_counts
WHERE order_year = (SELECT order_year FROM min_year);