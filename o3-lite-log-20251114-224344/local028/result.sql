WITH delivered AS (
    /* Select only delivered orders within 2016-2018 */
    SELECT
        DATE("order_delivered_customer_date")          AS delivered_date
    FROM
        "olist_orders"
    WHERE
        "order_status" = 'delivered'
        AND "order_delivered_customer_date" IS NOT NULL
        AND SUBSTR("order_delivered_customer_date", 1, 4) IN ('2016', '2017', '2018')
),
counts AS (
    /* Count delivered orders per month and year */
    SELECT
        CAST(STRFTIME('%m', delivered_date) AS INTEGER) AS month,
        CAST(STRFTIME('%Y', delivered_date) AS INTEGER) AS year,
        COUNT(*)                                        AS num_orders
    FROM delivered
    GROUP BY month, year
),
months AS (
    /* Helper list of all months to guarantee zero counts appear */
    SELECT 1 AS month UNION ALL
    SELECT 2 UNION ALL
    SELECT 3 UNION ALL
    SELECT 4 UNION ALL
    SELECT 5 UNION ALL
    SELECT 6 UNION ALL
    SELECT 7 UNION ALL
    SELECT 8 UNION ALL
    SELECT 9 UNION ALL
    SELECT 10 UNION ALL
    SELECT 11 UNION ALL
    SELECT 12
)
SELECT
    m.month                                            AS "month",
    COALESCE(SUM(CASE WHEN c.year = 2016 THEN c.num_orders END), 0) AS "2016",
    COALESCE(SUM(CASE WHEN c.year = 2017 THEN c.num_orders END), 0) AS "2017",
    COALESCE(SUM(CASE WHEN c.year = 2018 THEN c.num_orders END), 0) AS "2018"
FROM
    months m
LEFT JOIN counts c
    ON c.month = m.month
GROUP BY
    m.month
ORDER BY
    m.month;