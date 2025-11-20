WITH delivered AS (
    SELECT
        "order_id",
        STRFTIME('%Y', "order_purchase_timestamp") AS year,
        STRFTIME('%m', "order_purchase_timestamp") AS month
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
      AND STRFTIME('%Y', "order_purchase_timestamp") IN ('2016','2017','2018')
),
annual_counts AS (
    SELECT
        year,
        COUNT(*) AS delivered_orders
    FROM delivered
    GROUP BY year
),
min_year AS (
    SELECT
        year
    FROM annual_counts
    ORDER BY delivered_orders
    LIMIT 1
),
monthly_counts AS (
    SELECT
        year,
        month,
        COUNT(*) AS monthly_delivered_orders
    FROM delivered
    WHERE year = (SELECT year FROM min_year)
    GROUP BY year, month
)
SELECT
    MAX(monthly_delivered_orders) AS highest_monthly_delivered_orders
FROM monthly_counts;