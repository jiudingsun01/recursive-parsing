WITH delivered_year_counts AS (
    SELECT 
        CAST(strftime('%Y', "order_purchase_timestamp") AS INTEGER) AS year,
        COUNT(*) AS annual_delivered_orders
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
      AND CAST(strftime('%Y', "order_purchase_timestamp") AS INTEGER) IN (2016, 2017, 2018)
    GROUP BY year
),
year_with_lowest AS (
    SELECT year
    FROM delivered_year_counts
    ORDER BY annual_delivered_orders ASC
    LIMIT 1
),
monthly_counts AS (
    SELECT
        CAST(strftime('%Y', "order_purchase_timestamp") AS INTEGER) AS year,
        CAST(strftime('%m', "order_purchase_timestamp") AS INTEGER) AS month,
        COUNT(*) AS monthly_delivered_orders
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
    GROUP BY year, month
)
SELECT 
    MAX(monthly_delivered_orders) AS highest_monthly_delivered_orders
FROM monthly_counts
WHERE year = (SELECT year FROM year_with_lowest);