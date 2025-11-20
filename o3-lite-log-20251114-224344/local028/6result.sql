SELECT
    month                                   AS "month",
    SUM(CASE WHEN year = 2016 THEN cnt ELSE 0 END) AS "2016",
    SUM(CASE WHEN year = 2017 THEN cnt ELSE 0 END) AS "2017",
    SUM(CASE WHEN year = 2018 THEN cnt ELSE 0 END) AS "2018"
FROM (
    SELECT
        CAST(strftime('%m', "order_delivered_customer_date") AS INTEGER) AS month,
        CAST(strftime('%Y', "order_delivered_customer_date") AS INTEGER) AS year,
        COUNT(*) AS cnt
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
      AND "order_delivered_customer_date" IS NOT NULL
      AND CAST(strftime('%Y', "order_delivered_customer_date") AS INTEGER) IN (2016, 2017, 2018)
    GROUP BY year, month
) AS monthly_counts
GROUP BY month
ORDER BY month;