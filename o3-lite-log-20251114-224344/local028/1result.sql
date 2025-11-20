/*  Delivered orders per month for the years 2016-2018  */

WITH monthly_counts AS (
    /* 1.  Count delivered orders per YEAR–MONTH  */
    SELECT 
        CAST(strftime('%m', "order_purchase_timestamp") AS INTEGER) AS month,
        CAST(strftime('%Y', "order_purchase_timestamp") AS INTEGER) AS year,
        COUNT(*) AS orders_cnt
    FROM olist_orders
    WHERE "order_status" = 'delivered'
      AND CAST(strftime('%Y', "order_purchase_timestamp") AS INTEGER) IN (2016, 2017, 2018)
    GROUP BY year, month
)

SELECT
    mc.month                                   AS month,
    SUM(CASE WHEN mc.year = 2016 THEN mc.orders_cnt ELSE 0 END) AS "2016",
    SUM(CASE WHEN mc.year = 2017 THEN mc.orders_cnt ELSE 0 END) AS "2017",
    SUM(CASE WHEN mc.year = 2018 THEN mc.orders_cnt ELSE 0 END) AS "2018"
FROM monthly_counts AS mc
GROUP BY mc.month
ORDER BY mc.month;