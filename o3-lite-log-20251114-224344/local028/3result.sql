WITH months(m) AS (
    SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL
    SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL
    SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11 UNION ALL SELECT 12
),
delivered AS (
    SELECT
        CAST(strftime('%m', "order_delivered_customer_date") AS INTEGER) AS month,
        CAST(strftime('%Y', "order_delivered_customer_date") AS INTEGER) AS year
    FROM "olist_orders"
    WHERE "order_status" = 'delivered'
      AND "order_delivered_customer_date" IS NOT NULL
      AND CAST(strftime('%Y', "order_delivered_customer_date") AS INTEGER) IN (2016, 2017, 2018)
)
SELECT
    m.m AS month,
    COALESCE(SUM(CASE WHEN d.year = 2016 THEN 1 END), 0) AS "2016",
    COALESCE(SUM(CASE WHEN d.year = 2017 THEN 1 END), 0) AS "2017",
    COALESCE(SUM(CASE WHEN d.year = 2018 THEN 1 END), 0) AS "2018"
FROM months AS m
LEFT JOIN delivered AS d
  ON d.month = m.m
GROUP BY m.m
ORDER BY m.m;