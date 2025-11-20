/*  Cohort-based monthly retention for users whose very first completed
    (i.e., non-cancelled) purchase occurred in January 2020.

    For every month from February-2020 through December-2020 the query
    returns:
      • Month             – first day of the month (YYYY-MM)
      • Returning_Users   – distinct users from the cohort who purchased
                            again in that month
      • Cohort_Size       – total number of users in the January-2020 cohort
      • Retention_Rate    – Returning_Users ÷ Cohort_Size
*/

WITH converted_orders AS (
    SELECT
        "user_id",
        "status",
        TO_DATE(TO_TIMESTAMP_NTZ("created_at"/1000000))                              AS order_date,
        DATE_TRUNC('month', TO_DATE(TO_TIMESTAMP_NTZ("created_at"/1000000)))         AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "user_id" IS NOT NULL
      AND "status" <> 'Cancelled'                               -- keep only realised purchases
),

first_purchase AS (   -- first ever purchase per user (excluding cancelled)
    SELECT
        "user_id",
        MIN(order_date) AS first_purchase_date
    FROM converted_orders
    GROUP BY "user_id"
),

cohort AS (           -- users whose first purchase was in Jan-2020
    SELECT "user_id"
    FROM first_purchase
    WHERE first_purchase_date >= '2020-01-01'
      AND first_purchase_date  < '2020-02-01'
),

cohort_size AS (      -- total users in the cohort
    SELECT COUNT(DISTINCT "user_id") AS cohort_users
    FROM cohort
),

returns AS (          -- cohort users making at least one purchase in each month Feb-Dec 2020
    SELECT
        DATE_TRUNC('month', order_date)                  AS return_month,
        COUNT(DISTINCT co."user_id")                     AS returning_users
    FROM converted_orders  co
    JOIN cohort            c
      ON co."user_id" = c."user_id"
    WHERE order_date >= '2020-02-01'
      AND order_date <  '2021-01-01'
    GROUP BY 1
),

calendar_months AS (  -- generate all months Feb-Dec 2020 to keep months with zero returns
    SELECT DATE_TRUNC('month', DATEADD(month, seq4(), '2020-02-01'::DATE)) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 11))          -- Feb (0) … Dec (10)
)

SELECT
    TO_CHAR(cm.month_start, 'YYYY-MM')                                 AS "Month",
    COALESCE(r.returning_users, 0)                                     AS "Returning_Users",
    cs.cohort_users                                                    AS "Cohort_Size",
    ROUND(COALESCE(r.returning_users, 0) / cs.cohort_users::FLOAT, 4)  AS "Retention_Rate"
FROM       calendar_months  cm
CROSS JOIN cohort_size      cs
LEFT JOIN  returns          r  ON r.return_month = cm.month_start
ORDER BY   cm.month_start;