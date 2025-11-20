/* cohort-based monthly retention through the end of 2022 */
WITH orders_clean AS (   /* keep only actual purchases made until 2022-12-31 */
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP("created_at" / 1000000))           AS order_month
    FROM  THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
      AND TO_TIMESTAMP("created_at" / 1000000) < '2023-01-01'
      AND "user_id" IS NOT NULL
),

/* first (cohort) purchase month for every user */
cohorts AS (
    SELECT
        "user_id",
        MIN(order_month) AS cohort_month
    FROM orders_clean
    GROUP BY "user_id"
),

/* work out how many months after the cohort month each purchase happened (0-3) */
orders_lagged AS (
    SELECT
        o."user_id",
        c.cohort_month,
        DATEDIFF('month', c.cohort_month, o.order_month) AS months_since
    FROM orders_clean o
    JOIN cohorts      c ON o."user_id" = c."user_id"
    WHERE DATEDIFF('month', c.cohort_month, o.order_month) BETWEEN 0 AND 3
),

/* size of each cohort (distinct users whose first purchase was that month) */
cohort_size AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS cohort_users
    FROM cohorts
    GROUP BY cohort_month
),

/* number of distinct users purchasing in each month-since-cohort */
retention AS (
    SELECT
        cohort_month,
        months_since,
        COUNT(DISTINCT "user_id") AS retained_users
    FROM orders_lagged
    GROUP BY cohort_month, months_since
)

/* pivot to show retention percentages for months 0-3 */
SELECT
    cs.cohort_month,
    ROUND(100.0 * MAX(CASE WHEN r.months_since = 0 THEN r.retained_users END) / cs.cohort_users, 4) AS "first_month_pct",
    ROUND(100.0 * MAX(CASE WHEN r.months_since = 1 THEN r.retained_users END) / cs.cohort_users, 4) AS "second_month_pct",
    ROUND(100.0 * MAX(CASE WHEN r.months_since = 2 THEN r.retained_users END) / cs.cohort_users, 4) AS "third_month_pct",
    ROUND(100.0 * MAX(CASE WHEN r.months_since = 3 THEN r.retained_users END) / cs.cohort_users, 4) AS "fourth_month_pct"
FROM cohort_size cs
LEFT JOIN retention r
       ON cs.cohort_month = r.cohort_month
GROUP BY
    cs.cohort_month,
    cs.cohort_users
ORDER BY
    cs.cohort_month;