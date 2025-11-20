WITH monthly_delivered AS (
    -- count delivered orders per month for years 2016-2018
    SELECT 
        strftime('%Y', "order_purchase_timestamp") AS year,
        strftime('%m', "order_purchase_timestamp") AS month,
        COUNT(*) AS monthly_delivered_orders
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
      AND strftime('%Y', "order_purchase_timestamp") IN ('2016','2017','2018')
    GROUP BY year, month
),
annual_totals AS (
    -- total delivered orders per year
    SELECT 
        year,
        SUM(monthly_delivered_orders) AS annual_delivered_orders
    FROM monthly_delivered
    GROUP BY year
),
min_year AS (
    -- identify the year with the lowest annual total
    SELECT year
    FROM annual_totals
    ORDER BY annual_delivered_orders
    LIMIT 1
)
-- highest monthly volume within the year that has the lowest annual volume
SELECT 
    MAX(md.monthly_delivered_orders) AS highest_monthly_delivered_orders
FROM monthly_delivered md
JOIN min_year my ON md.year = my.year;