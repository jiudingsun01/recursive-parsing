WITH orders_filtered AS (
    /* 1.  Keep only real purchases (exclude cancelled) and convert the micro-second
          epoch in "created_at" to the first day of its month                  */
    SELECT
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at"/1000000)) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
),
/* 2.  First purchase month for every user */
first_purchase AS (
    SELECT
        "user_id",
        MIN(order_month) AS first_purchase_month
    FROM orders_filtered
    GROUP BY "user_id"
),
/* 3.  Cohort: users whose very first purchase was in January-2020 */
jan_2020_cohort AS (
    SELECT "user_id"
    FROM first_purchase
    WHERE first_purchase_month = DATE '2020-01-01'
),
/* 4.  Size of the January-2020 cohort */
cohort_size_cte AS (
    SELECT COUNT(DISTINCT "user_id") AS cohort_size
    FROM jan_2020_cohort
),
/* 5.  How many of those users purchased again in each later month of 2020? */
returns_by_month AS (
    SELECT
        order_month,
        COUNT(DISTINCT o."user_id") AS returned_users
    FROM orders_filtered o
    JOIN jan_2020_cohort c
      ON o."user_id" = c."user_id"
    WHERE o.order_month > DATE '2020-01-01'          -- after January 2020
      AND o.order_month < DATE '2021-01-01'          -- only within 2020
    GROUP BY order_month
)
/* 6.  Generate months Feb-2020 to Dec-2020 and combine with return counts */
SELECT
       m.month                       AS return_month,
       COALESCE(r.returned_users,0)  AS returned_user_count,
       s.cohort_size,
       ROUND(COALESCE(r.returned_users,0) / s.cohort_size, 4) AS proportion_returned
FROM (
        /* months Feb-2020 (offset 0) through Dec-2020 (offset 10) */
        SELECT DATEADD(month, SEQ4(), DATE '2020-02-01') AS month
        FROM TABLE(GENERATOR(ROWCOUNT => 11))
     ) m
LEFT  JOIN returns_by_month r
       ON m.month = r.order_month
CROSS JOIN cohort_size_cte s
ORDER BY m.month;