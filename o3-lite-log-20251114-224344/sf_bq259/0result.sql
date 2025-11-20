WITH orders_2022 AS (          /* all purchases (non-cancelled) up to 31-Dec-2022 */
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at" / 1000000)) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "created_at" < 1672531200000000                -- 2023-01-01 00:00:00 µs
      AND "status" <> 'Cancelled'                        -- real purchases only
      AND "user_id" IS NOT NULL
),

user_first_month AS (          /* cohort: the month of each user's first purchase */
    SELECT
        "user_id",
        MIN(order_month) AS first_month
    FROM orders_2022
    GROUP BY "user_id"
),

orders_with_offset AS (        /* offset of every later purchase (0-3 months)    */
    SELECT
        o."user_id",
        uf.first_month,
        o.order_month,
        DATEDIFF('month', uf.first_month, o.order_month) AS month_offset
    FROM orders_2022 o
    JOIN user_first_month uf
      ON o."user_id" = uf."user_id"
    WHERE DATEDIFF('month', uf.first_month, o.order_month) BETWEEN 0 AND 3
),

cohort_totals AS (             /* number of users in each cohort (denominator)   */
    SELECT
        first_month,
        COUNT(DISTINCT "user_id") AS total_users
    FROM user_first_month
    GROUP BY first_month
),

cohort_by_month AS (           /* users purchasing in each offset month          */
    SELECT
        first_month,
        month_offset,
        COUNT(DISTINCT "user_id") AS users_in_month
    FROM orders_with_offset
    GROUP BY first_month, month_offset
)

SELECT
    TO_CHAR(ct.first_month, 'YYYY-MM')                                                       AS cohort_month,
    ROUND(100 * COALESCE(MAX(CASE WHEN cbm.month_offset = 0 THEN cbm.users_in_month END),0)
          / ct.total_users, 4)                                                               AS pct_month_1,
    ROUND(100 * COALESCE(MAX(CASE WHEN cbm.month_offset = 1 THEN cbm.users_in_month END),0)
          / ct.total_users, 4)                                                               AS pct_month_2,
    ROUND(100 * COALESCE(MAX(CASE WHEN cbm.month_offset = 2 THEN cbm.users_in_month END),0)
          / ct.total_users, 4)                                                               AS pct_month_3,
    ROUND(100 * COALESCE(MAX(CASE WHEN cbm.month_offset = 3 THEN cbm.users_in_month END),0)
          / ct.total_users, 4)                                                               AS pct_month_4
FROM cohort_totals ct
LEFT JOIN cohort_by_month cbm
       ON ct.first_month = cbm.first_month
GROUP BY ct.first_month, ct.total_users
ORDER BY ct.first_month;