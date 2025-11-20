WITH ordered_purchases AS (   -- every non-cancelled order with a usable timestamp
    SELECT
        "user_id",
        TO_TIMESTAMP("created_at"/1000000)        AS order_ts       -- micro-seconds → seconds → timestamp
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
),

first_orders AS (            -- first-ever purchase for every user
    SELECT
        "user_id",
        MIN(order_ts)         AS first_order_ts
    FROM ordered_purchases
    GROUP BY "user_id"
),

cohort_users AS (            -- users whose very first purchase was in Jan-2020
    SELECT "user_id"
    FROM   first_orders
    WHERE  DATE_TRUNC('month', first_order_ts) = DATE '2020-01-01'
),

subsequent_orders AS (       -- any later 2020 purchases made by the cohort
    SELECT
        op."user_id",
        DATE_TRUNC('month', op.order_ts) AS order_month
    FROM   ordered_purchases op
    JOIN   cohort_users     cu  ON cu."user_id" = op."user_id"
    WHERE  op.order_ts >= DATE '2020-02-01'      -- after the cohort month
      AND  op.order_ts <  DATE '2021-01-01'      -- limit to year-2020
),

cohort_size AS (             -- total users in the cohort (denominator)
    SELECT COUNT(*) AS n FROM cohort_users
),

calendar_2020 AS (           -- list of month beginnings Feb-2020 … Dec-2020
    SELECT DATEADD(month, seq4(), DATE '2020-02-01') AS month_start
    FROM   TABLE(GENERATOR(ROWCOUNT => 11))          -- 11 months
)

SELECT
    c.month_start                              AS month,
    COALESCE(COUNT(DISTINCT so."user_id"),0)   AS returning_users,
    ROUND(
        COALESCE(COUNT(DISTINCT so."user_id"),0) / cs.n
        ,4)                                    AS retention_rate   -- proportion
FROM          calendar_2020           c
LEFT  JOIN    subsequent_orders  so  ON so.order_month = c.month_start
CROSS JOIN    cohort_size        cs
GROUP BY      c.month_start, cs.n
ORDER BY      c.month_start;