WITH orders AS (   -- all non-cancelled orders up to the end of 2022
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at"/1000000))             AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE TO_TIMESTAMP_NTZ("created_at"/1000000) < '2023-01-01'   -- use data through 2022-12-31
      AND "status" <> 'Cancelled'
),

cohort AS (        -- each user’s first-purchase month (the cohort month)
    SELECT
        "user_id",
        MIN(order_month) AS cohort_month
    FROM orders
    GROUP BY "user_id"
),

user_cohort_months AS (      -- months 0-3 in which each user purchased
    SELECT
        o."user_id",
        c.cohort_month,
        DATEDIFF('month', c.cohort_month, o.order_month) AS month_number
    FROM orders o
    JOIN cohort c
      ON o."user_id" = c."user_id"
    WHERE DATEDIFF('month', c.cohort_month, o.order_month) BETWEEN 0 AND 3
    GROUP BY o."user_id", c.cohort_month, month_number
),

cohort_size AS (              -- size of every cohort
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS cohort_users
    FROM cohort
    GROUP BY cohort_month
),

retention AS (                -- # users active in each month number per cohort
    SELECT
        cohort_month,
        month_number,
        COUNT(DISTINCT "user_id") AS active_users
    FROM user_cohort_months
    GROUP BY cohort_month, month_number
)

/* ---------------------------------------------------
   pivot the retention numbers into percentages
   --------------------------------------------------- */
SELECT
    cs.cohort_month,
    ROUND( (COALESCE(MAX(CASE WHEN r.month_number = 0 THEN r.active_users END),0)
           / cs.cohort_users) * 100 , 4) AS first_month_pct,
    ROUND( (COALESCE(MAX(CASE WHEN r.month_number = 1 THEN r.active_users END),0)
           / cs.cohort_users) * 100 , 4) AS second_month_pct,
    ROUND( (COALESCE(MAX(CASE WHEN r.month_number = 2 THEN r.active_users END),0)
           / cs.cohort_users) * 100 , 4) AS third_month_pct,
    ROUND( (COALESCE(MAX(CASE WHEN r.month_number = 3 THEN r.active_users END),0)
           / cs.cohort_users) * 100 , 4) AS fourth_month_pct
FROM cohort_size cs
LEFT JOIN retention r
       ON cs.cohort_month = r.cohort_month
GROUP BY cs.cohort_month, cs.cohort_users
ORDER BY cs.cohort_month;