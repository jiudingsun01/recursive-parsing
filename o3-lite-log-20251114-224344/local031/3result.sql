WITH delivered AS (
    SELECT
        order_id,
        substr(order_purchase_timestamp, 1, 4)  AS yr,
        substr(order_purchase_timestamp, 1, 7)  AS yr_mo
    FROM olist_orders
    WHERE order_status = 'delivered'
      AND substr(order_purchase_timestamp, 1, 4) IN ('2016', '2017', '2018')
),
year_totals AS (
    SELECT
        yr,
        COUNT(*) AS year_cnt
    FROM delivered
    GROUP BY yr
),
lowest_year AS (
    SELECT yr
    FROM year_totals
    ORDER BY year_cnt
    LIMIT 1
),
month_totals AS (
    SELECT
        yr_mo,
        COUNT(*) AS month_cnt
    FROM delivered
    WHERE yr = (SELECT yr FROM lowest_year)
    GROUP BY yr_mo
)
SELECT
    MAX(month_cnt) AS highest_monthly_delivered_orders
FROM month_totals;