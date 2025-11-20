WITH orders_clean AS (          -- 1. take only real purchases up to 2022-12-31
    SELECT
        "user_id",
        TO_DATE(TO_TIMESTAMP_NTZ("created_at"/1000000))          AS order_date      -- convert µs to DATE
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "status" <> 'Cancelled'
      AND TO_TIMESTAMP_NTZ("created_at"/1000000) < '2023-01-01'  -- keep data up to end-2022
      AND "user_id" IS NOT NULL
),

first_purchase AS (            -- 2. each user’s first purchase month (the cohort month)
    SELECT
        "user_id",
        DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM orders_clean
    GROUP BY "user_id"
),

orders_w_offset AS (           -- 3. every purchase with its month-offset from the cohort month
    SELECT
        o."user_id",
        f.cohort_month,
        DATE_TRUNC('month', o.order_date)                         AS order_month,
        DATEDIFF('month', f.cohort_month, DATE_TRUNC('month', o.order_date)) AS month_offset
    FROM orders_clean o
    JOIN first_purchase f USING ("user_id")
    WHERE DATEDIFF('month', f.cohort_month, DATE_TRUNC('month', o.order_date)) BETWEEN 0 AND 3
),

dedup_user_month AS (          -- 4. keep at most one record per (cohort, user, offset)
    SELECT DISTINCT
        cohort_month,
        "user_id",
        month_offset
    FROM orders_w_offset
),

cohort_sizes AS (              -- 5. total users in each cohort
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS total_users
    FROM first_purchase
    GROUP BY cohort_month
),

retention AS (                 -- 6. users retained in months 0-3
    SELECT
        cohort_month,
        month_offset,
        COUNT(DISTINCT "user_id") AS users_retained
    FROM dedup_user_month
    GROUP BY cohort_month, month_offset
)

-- 7. final pivot: percentage of cohort purchasing again in months 0-3
SELECT
    c.cohort_month                                              AS "COHORT_MONTH",
    ROUND(100 * r0.users_retained / c.total_users, 4) AS "PCT_MONTH_0",
    ROUND(100 * r1.users_retained / c.total_users, 4) AS "PCT_MONTH_1",
    ROUND(100 * r2.users_retained / c.total_users, 4) AS "PCT_MONTH_2",
    ROUND(100 * r3.users_retained / c.total_users, 4) AS "PCT_MONTH_3"
FROM cohort_sizes c
LEFT JOIN retention r0 ON r0.cohort_month = c.cohort_month AND r0.month_offset = 0
LEFT JOIN retention r1 ON r1.cohort_month = c.cohort_month AND r1.month_offset = 1
LEFT JOIN retention r2 ON r2.cohort_month = c.cohort_month AND r2.month_offset = 2
LEFT JOIN retention r3 ON r3.cohort_month = c.cohort_month AND r3.month_offset = 3
ORDER BY c.cohort_month;