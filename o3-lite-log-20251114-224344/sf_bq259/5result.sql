WITH purchases AS (   /* all real (non–cancelled) orders through 2022 */
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at" / 1000000))  AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE
          TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) < '2023-01-01'      -- keep data up to 2022-12-31
      AND "user_id" IS NOT NULL
      AND ( "status" IS NULL OR UPPER("status") <> 'CANCELLED' )
),                                                             
cohorts AS (   /* month of first purchase for every user */
    SELECT
        "user_id",
        MIN(order_month) AS cohort_month
    FROM purchases
    GROUP BY "user_id"
),
user_months AS (   /* months 0-3 after first purchase for every user */
    SELECT
        p."user_id",
        c.cohort_month,
        DATEDIFF('month', c.cohort_month, p.order_month) AS months_since
    FROM purchases p
    JOIN cohorts  c ON p."user_id" = c."user_id"
    WHERE DATEDIFF('month', c.cohort_month, p.order_month) BETWEEN 0 AND 3
),
users_in_month AS (   /* distinct users that bought in each offset-month */
    SELECT
        cohort_month,
        months_since,
        COUNT(DISTINCT "user_id") AS users_in_period
    FROM user_months
    GROUP BY cohort_month, months_since
),
cohort_sizes AS (   /* size of every cohort */
    SELECT
        cohort_month,
        COUNT(DISTINCT "user_id") AS cohort_size
    FROM cohorts
    GROUP BY cohort_month
),
final AS (   /* compute percentages for months 0-3 */
    SELECT
        cs.cohort_month,
        ROUND(100 * COALESCE(MAX(CASE WHEN um.months_since = 0 THEN um.users_in_period END), 0) / cs.cohort_size , 4) AS pct_month1,
        ROUND(100 * COALESCE(MAX(CASE WHEN um.months_since = 1 THEN um.users_in_period END), 0) / cs.cohort_size , 4) AS pct_month2,
        ROUND(100 * COALESCE(MAX(CASE WHEN um.months_since = 2 THEN um.users_in_period END), 0) / cs.cohort_size , 4) AS pct_month3,
        ROUND(100 * COALESCE(MAX(CASE WHEN um.months_since = 3 THEN um.users_in_period END), 0) / cs.cohort_size , 4) AS pct_month4
    FROM cohort_sizes cs
    LEFT JOIN users_in_month um
           ON cs.cohort_month = um.cohort_month
    GROUP BY cs.cohort_month, cs.cohort_size
)
SELECT
    cohort_month                              AS "COHORT_MONTH",
    pct_month1                                AS "PCT_USERS_MONTH_1",
    pct_month2                                AS "PCT_USERS_MONTH_2",
    pct_month3                                AS "PCT_USERS_MONTH_3",
    pct_month4                                AS "PCT_USERS_MONTH_4"
FROM final
ORDER BY cohort_month;