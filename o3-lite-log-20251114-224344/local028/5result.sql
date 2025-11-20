SELECT 
    month                                                        AS "Month",
    SUM(CASE WHEN year = 2016 THEN total ELSE 0 END)             AS "2016",
    SUM(CASE WHEN year = 2017 THEN total ELSE 0 END)             AS "2017",
    SUM(CASE WHEN year = 2018 THEN total ELSE 0 END)             AS "2018"
FROM  (
    /* Count delivered orders by year & month (using the actual delivery date) */
    SELECT
        STRFTIME('%m', "order_delivered_customer_date")          AS month,
        CAST(STRFTIME('%Y', "order_delivered_customer_date") AS INTEGER) AS year,
        COUNT(*)                                                 AS total
    FROM   olist_orders
    WHERE  "order_status" = 'delivered'
      AND  "order_delivered_customer_date" IS NOT NULL
      AND  CAST(STRFTIME('%Y', "order_delivered_customer_date") AS INTEGER) IN (2016, 2017, 2018)
    GROUP BY year, month
) AS sub
GROUP BY month
ORDER BY month;