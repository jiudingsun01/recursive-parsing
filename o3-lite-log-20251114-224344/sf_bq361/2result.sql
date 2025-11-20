/*  Cohort: users whose very first purchase happened in January-2020.
    For each later month in 2020 (Feb-Dec) calculate the share of those
    cohort users who made at least one additional purchase.          */

WITH orders_clean AS (   -- turn micro-second epoch into a real timestamp
    SELECT
        "user_id",
        TO_TIMESTAMP_NTZ(FLOOR("created_at" / 1000000)) AS order_ts
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "user_id" IS NOT NULL
),

first_purchase AS (      -- first-ever purchase date per user
    SELECT
        "user_id",
        MIN(order_ts) AS first_purchase_ts
    FROM orders_clean
    GROUP BY "user_id"
),

jan2020_cohort AS (      -- users whose very first purchase fell in Jan-2020
    SELECT "user_id"
    FROM first_purchase
    WHERE DATE_TRUNC('MONTH', first_purchase_ts) = '2020-01-01'   -- Jan-2020
),

cohort_size AS (         -- total number of cohort users
    SELECT COUNT(*) AS cnt FROM jan2020_cohort
),

orders_2020_rest AS (    -- all later 2020 orders (Feb-Dec) made by anybody
    SELECT
        "user_id",
        DATE_TRUNC('MONTH', order_ts) AS order_month
    FROM orders_clean
    WHERE order_ts >= '2020-02-01'       -- start Feb-2020
      AND order_ts <  '2021-01-01'       -- end Dec-2020
),

cohort_returns AS (      -- cohort members who returned in each month
    SELECT DISTINCT
        o.order_month,
        c."user_id"
    FROM jan2020_cohort      c
    JOIN orders_2020_rest    o USING ("user_id")
)

/* Final: returning users and proportion for each month */
SELECT
    TO_CHAR(order_month, 'YYYY-MM')                 AS "month",
    COUNT(DISTINCT "user_id")                       AS "returning_users",
    ROUND(
        COUNT(DISTINCT "user_id") 
        / (SELECT cnt FROM cohort_size)::FLOAT
    , 4)                                            AS "proportion_of_cohort"
FROM cohort_returns
GROUP BY order_month
ORDER BY order_month;