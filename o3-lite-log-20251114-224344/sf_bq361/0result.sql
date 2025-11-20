WITH first_orders AS (   -- find each user's first‐ever purchase date
    SELECT 
        "user_id",
        MIN(TO_DATE(TO_TIMESTAMP_NTZ("created_at"/1000000))) AS first_order_date
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    GROUP BY "user_id"
),
jan2020_cohort AS (      -- users whose first purchase was in Jan-2020
    SELECT "user_id"
    FROM first_orders
    WHERE first_order_date >= '2020-01-01'
      AND first_order_date <  '2020-02-01'
),
orders_2020 AS (         -- orders these users placed during 2020
    SELECT
        o."user_id",
        DATE_TRUNC('month', TO_DATE(TO_TIMESTAMP_NTZ(o."created_at"/1000000))) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS" o
    JOIN jan2020_cohort c
      ON o."user_id" = c."user_id"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ(o."created_at"/1000000)) BETWEEN '2020-01-01' AND '2020-12-31'
),
returned AS (            -- distinct users who returned per month (exclude Jan)
    SELECT
        order_month,
        COUNT(DISTINCT "user_id") AS users_returned
    FROM orders_2020
    WHERE order_month > '2020-01-01'  -- only months AFTER the cohort month
    GROUP BY order_month
),
cohort_size AS (         -- total size of the Jan-2020 cohort
    SELECT COUNT(*) AS total_users
    FROM jan2020_cohort
),
month_list AS (          -- generate Feb-Dec 2020 month buckets
    SELECT DATE_TRUNC('month', DATEADD(month, seq4(), '2020-02-01')) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 11))   -- 0-10 => Feb-Dec
)
SELECT 
    TO_CHAR(m.month_start, 'YYYY-MM')              AS "month",
    COALESCE(r.users_returned, 0)                  AS "users_returned",
    c.total_users                                  AS "total_cohort_users",
    ROUND(COALESCE(r.users_returned, 0) / NULLIF(c.total_users, 0), 4) AS "retention_rate"
FROM month_list m
LEFT JOIN returned r
       ON m.month_start = r.order_month
CROSS JOIN cohort_size c
ORDER BY m.month_start;