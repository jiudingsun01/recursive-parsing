WITH orders_cte AS (   -- 1.  keep only non-cancelled orders created on/ before 2022-12-31
    SELECT
        "user_id",
        TO_TIMESTAMP_NTZ("created_at"/1000000)                       AS order_ts,
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at"/1000000))  AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "status" <> 'Cancelled'
      AND TO_TIMESTAMP_NTZ("created_at"/1000000) < '2023-01-01'
      AND "user_id" IS NOT NULL
),
first_orders AS (      -- 2.  each user’s first-purchase (cohort) month
    SELECT
        "user_id",
        MIN(order_month) AS cohort_month
    FROM orders_cte
    GROUP BY "user_id"
),
user_orders AS (       -- 3.  every purchase mapped to cohort & month offset (0-3)
    SELECT
        o."user_id",
        f.cohort_month,
        o.order_month,
        DATEDIFF(month, f.cohort_month, o.order_month) AS months_since_cohort
    FROM orders_cte o
    JOIN first_orders f
      ON o."user_id" = f."user_id"
    WHERE DATEDIFF(month, f.cohort_month, o.order_month) BETWEEN 0 AND 3
),
retention AS (         -- 4.  users active in each offset month
    SELECT
        cohort_month,
        months_since_cohort,
        COUNT(DISTINCT "user_id") AS users_in_period
    FROM user_orders
    GROUP BY
        cohort_month,
        months_since_cohort
),
cohort_sizes AS (      -- 5.  size of each cohort
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS cohort_size
    FROM first_orders
    GROUP BY cohort_month
),
retention_rates AS (   -- 6.  percentage of cohort active in each offset month
    SELECT
        r.cohort_month,
        r.months_since_cohort,
        r.users_in_period,
        c.cohort_size,
        ROUND(r.users_in_period::FLOAT / c.cohort_size, 4) AS retention_pct
    FROM retention r
    JOIN cohort_sizes c
      ON r.cohort_month = c.cohort_month
)
-- 7.  pivot to show 1st–4th-month retention percentages
SELECT
    cohort_month,
    cohort_size,
    COALESCE(MAX(CASE WHEN months_since_cohort = 0 THEN retention_pct END),0) AS first_month_pct,
    COALESCE(MAX(CASE WHEN months_since_cohort = 1 THEN retention_pct END),0) AS second_month_pct,
    COALESCE(MAX(CASE WHEN months_since_cohort = 2 THEN retention_pct END),0) AS third_month_pct,
    COALESCE(MAX(CASE WHEN months_since_cohort = 3 THEN retention_pct END),0) AS fourth_month_pct
FROM retention_rates
GROUP BY
    cohort_month,
    cohort_size
ORDER BY
    cohort_month;