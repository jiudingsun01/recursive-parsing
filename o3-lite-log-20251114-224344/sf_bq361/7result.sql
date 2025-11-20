/*  Cohort analysis for users whose first purchase happened in January-2020.
    For every subsequent month of 2020 (Feb-Dec) we show the share of those
    cohort users who placed at least one additional order in that month.    */

WITH orders AS (    -- keep only real (non-cancelled) orders
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP("created_at", 6)) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
      AND "user_id" IS NOT NULL
),

first_purchase AS (    -- first purchase month for every user
    SELECT
        "user_id",
        MIN(order_month) AS first_month
    FROM orders
    GROUP BY "user_id"
),

cohort_users AS (      -- the January-2020 cohort
    SELECT "user_id"
    FROM first_purchase
    WHERE first_month = '2020-01-01'
),

months2020 AS (        -- list of months Feb-2020 … Dec-2020
    SELECT DATEADD('month', seq4(), TO_DATE('2020-02-01')) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 11))   /* 11 months: Feb-Dec */
),

cohort_activity AS (   -- how many cohort users ordered in every month
    SELECT
        m.month_start,
        COUNT(DISTINCT o."user_id") AS active_users
    FROM months2020 m
    LEFT JOIN orders o
           ON  o.order_month = m.month_start
           AND o."user_id" IN (SELECT "user_id" FROM cohort_users)
    GROUP BY m.month_start
),

cohort_size AS (       -- total users in the January-2020 cohort
    SELECT COUNT(*) AS total_users
    FROM cohort_users
)

SELECT
    TO_CHAR(month_start, 'YYYY-MM')                   AS "month",
    ROUND(active_users / total_users, 4)              AS "returning_user_proportion"
FROM cohort_activity, cohort_size
ORDER BY month_start;