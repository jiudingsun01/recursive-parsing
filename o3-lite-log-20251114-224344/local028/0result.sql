WITH
    months(month_num) AS (          -- create a list of months 1-12
        SELECT 1
        UNION ALL
        SELECT month_num + 1 FROM months WHERE month_num < 12
    ),
    delivered AS (                  -- keep only delivered orders (2016-2018)
        SELECT
            CAST(strftime('%Y', order_delivered_customer_date) AS INTEGER)  AS year_delivered,
            CAST(strftime('%m', order_delivered_customer_date) AS INTEGER)  AS month_delivered
        FROM olist_orders
        WHERE order_status = 'delivered'
          AND order_delivered_customer_date IS NOT NULL
          AND CAST(strftime('%Y', order_delivered_customer_date) AS INTEGER) IN (2016, 2017, 2018)
    )

SELECT
    m.month_num                                                           AS month,
    COALESCE(SUM(CASE WHEN d.year_delivered = 2016 THEN 1 END), 0)        AS "2016",
    COALESCE(SUM(CASE WHEN d.year_delivered = 2017 THEN 1 END), 0)        AS "2017",
    COALESCE(SUM(CASE WHEN d.year_delivered = 2018 THEN 1 END), 0)        AS "2018"
FROM months m
LEFT JOIN delivered d
       ON m.month_num = d.month_delivered
GROUP BY m.month_num
ORDER BY m.month_num;