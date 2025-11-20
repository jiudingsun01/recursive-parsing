WITH orders_filtered AS (   -- keep only real purchases up to the end of 2022
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP("created_at" / 1000000))   AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "created_at" < 1672531200000000          -- 2023-01-01 00:00:00 UTC
      AND "status" <> 'Cancelled'                  -- ignore cancelled orders
      AND "user_id" IS NOT NULL
),


user_cohorts AS (          -- first-purchase month (cohort) for every user
    SELECT
        "user_id",
        MIN(order_month) AS cohort_month
    FROM orders_filtered
    GROUP BY "user_id"
),


orders_with_cohort AS (    -- every purchase + how many months since the first one
    SELECT
        o."user_id",
        c.cohort_month,
        DATEDIFF('month', c.cohort_month, o.order_month) AS months_since_first
    FROM orders_filtered o
    JOIN user_cohorts c
          ON o."user_id" = c."user_id"
    WHERE DATEDIFF('month', c.cohort_month, o.order_month) BETWEEN 0 AND 3
),


distinct_users_per_month AS (   -- users who purchased in each elapsed-month bucket
    SELECT
        cohort_month,
        months_since_first,
        COUNT(DISTINCT "user_id") AS users_in_period
    FROM orders_with_cohort
    GROUP BY cohort_month, months_since_first
),


cohort_sizes AS (          -- total users in every cohort (month 0)
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS cohort_users
    FROM user_cohorts
    GROUP BY cohort_month
),


retention AS (             -- calculate percentages for months 0-3
    SELECT
        c.cohort_month,
        c.cohort_users,
        ROUND(100.0 * COALESCE(MAX(CASE WHEN d.months_since_first = 0 THEN d.users_in_period END), 0) / c.cohort_users, 4) AS month_1_pct,
        ROUND(100.0 * COALESCE(MAX(CASE WHEN d.months_since_first = 1 THEN d.users_in_period END), 0) / c.cohort_users, 4) AS month_2_pct,
        ROUND(100.0 * COALESCE(MAX(CASE WHEN d.months_since_first = 2 THEN d.users_in_period END), 0) / c.cohort_users, 4) AS month_3_pct,
        ROUND(100.0 * COALESCE(MAX(CASE WHEN d.months_since_first = 3 THEN d.users_in_period END), 0) / c.cohort_users, 4) AS month_4_pct
    FROM cohort_sizes          c
    LEFT JOIN distinct_users_per_month d
           ON c.cohort_month = d.cohort_month
    GROUP BY c.cohort_month, c.cohort_users
)

SELECT
    cohort_month,
    cohort_users,
    month_1_pct,   -- month of first purchase
    month_2_pct,   -- second month since first purchase
    month_3_pct,   -- third month since first purchase
    month_4_pct    -- fourth month since first purchase
FROM retention
ORDER BY cohort_month;