/*  Cohort-based retention (first four months) for all users whose first
    purchase occurred on or before 31-Dec-2022.                           */

WITH orders AS (   --------------------------------------------------------
/* Filter orders up to the end of 2022 and keep only the month component */
SELECT
        "user_id",
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ("created_at" / 1000000) ) AS order_month
FROM   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
WHERE  TO_TIMESTAMP_NTZ("created_at" / 1000000) < '2023-01-01'
),                                                                        
cohort AS (   ------------------------------------------------------------
/* First-purchase (cohort) month for every user                           */
SELECT  "user_id",
        MIN(order_month) AS cohort_month
FROM    orders
GROUP BY "user_id"
),                                                                        
orders_with_cohort AS (   ------------------------------------------------
/* Attach cohort information to every order and keep only the first
   four months (month 0 = cohort month)                                   */
SELECT
        o."user_id",
        c.cohort_month,
        o.order_month,
        DATEDIFF(month, c.cohort_month, o.order_month) AS months_since_first
FROM    orders o
JOIN    cohort c
       ON o."user_id" = c."user_id"
WHERE   DATEDIFF(month, c.cohort_month, o.order_month) BETWEEN 0 AND 3
),                                                                        
users_per_month AS (   ---------------------------------------------------
/* Distinct users purchasing in each (cohort, month_n) combination        */
SELECT
        cohort_month,
        months_since_first,
        COUNT(DISTINCT "user_id")                  AS users_in_period
FROM    orders_with_cohort
GROUP BY cohort_month, months_since_first
),                                                                        
cohort_size AS (   -------------------------------------------------------
/* Number of users in every cohort                                        */
SELECT
        cohort_month,
        COUNT(DISTINCT "user_id")                  AS cohort_users
FROM    cohort
GROUP BY cohort_month
),                                                                        
retention AS (   ---------------------------------------------------------
/* Join cohort size with the active users of each subsequent month and
   compute the retention percentage                                        */
SELECT
        cs.cohort_month,
        up.months_since_first,
        up.users_in_period,
        cs.cohort_users,
        (up.users_in_period * 100.0) / cs.cohort_users AS retention_pct
FROM    cohort_size cs
LEFT JOIN users_per_month up
       ON cs.cohort_month = up.cohort_month
)                                                                         
/* Pivot the four retention columns and round to 4 decimals               */
SELECT
        cohort_month,
        ROUND( MAX( CASE WHEN months_since_first = 0 THEN retention_pct END ), 4 ) AS month_1_pct,
        ROUND( MAX( CASE WHEN months_since_first = 1 THEN retention_pct END ), 4 ) AS month_2_pct,
        ROUND( MAX( CASE WHEN months_since_first = 2 THEN retention_pct END ), 4 ) AS month_3_pct,
        ROUND( MAX( CASE WHEN months_since_first = 3 THEN retention_pct END ), 4 ) AS month_4_pct
FROM    retention
GROUP BY cohort_month
ORDER BY cohort_month;