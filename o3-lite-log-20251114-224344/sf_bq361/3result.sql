/*  1.  Identify the cohort:
        all users whose very first purchase happened in January-2020.
    2.  For every later month of 2020 (Feb-Dec), count how many of those
        cohort users made at least one purchase.
    3.  Divide the returning-user count by the total cohort size to obtain
        the proportion (retention rate).                                                */

WITH user_first_purchase AS (
    SELECT
        "user_id",
        MIN(TO_DATE(TO_TIMESTAMP_LTZ("created_at" / 1000000))) AS first_purchase_date
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    GROUP BY "user_id"
),

cohort_jan_2020 AS (            -- users whose FIRST purchase was in Jan-2020
    SELECT "user_id"
    FROM user_first_purchase
    WHERE DATE_TRUNC('month', first_purchase_date) = '2020-01-01'
),

orders_2020 AS (                 -- all 2020 orders (Jan-Dec)
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_DATE(TO_TIMESTAMP_LTZ("created_at" / 1000000))) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE TO_DATE(TO_TIMESTAMP_LTZ("created_at" / 1000000)) BETWEEN '2020-01-01' AND '2020-12-31'
),

retention AS (
    SELECT
        o.order_month,
        COUNT(DISTINCT o."user_id") AS users_returned
    FROM orders_2020 o
    JOIN cohort_jan_2020 c
      ON o."user_id" = c."user_id"
    WHERE o.order_month > '2020-01-01'      -- months AFTER the cohort month
    GROUP BY o.order_month
)

SELECT
    TO_CHAR(order_month, 'YYYY-MM')                    AS month,
    users_returned,
    cohort_size,
    ROUND(users_returned / cohort_size, 4)             AS proportion_returned
FROM retention
CROSS JOIN (SELECT COUNT(*) AS cohort_size FROM cohort_jan_2020) AS cs
ORDER BY month;