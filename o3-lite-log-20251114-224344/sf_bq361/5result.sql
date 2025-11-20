WITH valid_orders AS (
    -- keep only non-cancelled orders and convert microseconds to DATE
    SELECT
        "user_id",
        TO_DATE( TO_TIMESTAMP( "created_at" / 1000000.0 ) )        AS order_date
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
      AND "user_id" IS NOT NULL
),

-- first purchase (first ever order) for every user
first_purchase AS (
    SELECT
        "user_id",
        MIN(order_date) AS first_order_date
    FROM valid_orders
    GROUP BY "user_id"
),

-- cohort: users whose very first purchase was in January-2020
jan2020_cohort AS (
    SELECT "user_id"
    FROM first_purchase
    WHERE DATE_TRUNC('month', first_order_date) = DATE '2020-01-01'
),

-- all 2020 orders (Feb-Dec) placed by the January-2020 cohort
cohort_orders_2020 AS (
    SELECT
        vo."user_id",
        DATE_TRUNC('month', vo.order_date) AS order_month
    FROM valid_orders  vo
    JOIN jan2020_cohort c
      ON vo."user_id" = c."user_id"
    WHERE vo.order_date >= DATE '2020-02-01'      -- months after the first-purchase month
      AND vo.order_date <  DATE '2021-01-01'      -- limit to year-2020
),

-- number of returning users per month
monthly_returning AS (
    SELECT
        order_month,
        COUNT(DISTINCT "user_id") AS returning_users
    FROM cohort_orders_2020
    GROUP BY order_month
),

-- total size of January-2020 cohort
cohort_size AS (
    SELECT COUNT(*) AS cnt FROM jan2020_cohort
)

-- final result: proportion of cohort that returned each month
SELECT
    TO_CHAR(order_month, 'YYYY-MM')                              AS "month",
    returning_users,
    cohort_size.cnt                                              AS cohort_size,
    ROUND(returning_users::FLOAT / cohort_size.cnt, 4)           AS returning_user_proportion
FROM monthly_returning
CROSS JOIN cohort_size
ORDER BY "month";