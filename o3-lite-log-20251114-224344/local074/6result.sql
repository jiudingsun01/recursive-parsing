WITH
-- 1.  find min and max transaction dates in the whole table
date_bounds AS (
    SELECT 
        date(min("txn_date")) AS min_date,
        date(max("txn_date")) AS max_date
    FROM "customer_transactions"
),

-- 2. create a month calendar from the earliest txn month to the latest txn month
month_series AS (
    /* month_start will always be the first day of each month */
    SELECT date(min_date, 'start of month') AS month_start
    FROM date_bounds
    UNION ALL
    SELECT date(month_start, '+1 month')
    FROM month_series, date_bounds
    WHERE month_start < date(max_date, 'start of month')
),

-- 3. list of every customer
customers AS (
    SELECT DISTINCT "customer_id"
    FROM "customer_transactions"
),

-- 4. skeleton: every customer × every month in the series
customer_calendar AS (
    SELECT 
        c.customer_id,
        m.month_start
    FROM customers c
    CROSS JOIN month_series m
),

-- 5. monthly change (+ for deposits, – for withdrawals) for each customer
monthly_activity AS (
    SELECT
        customer_id,
        date(txn_date, 'start of month')  AS month_start,
        SUM(
            CASE 
                WHEN lower(txn_type) = 'deposit'  THEN  txn_amount
                WHEN lower(txn_type) = 'withdraw' THEN -txn_amount
                ELSE 0
            END
        ) AS monthly_change
    FROM "customer_transactions"
    GROUP BY customer_id, month_start
),

-- 6. attach activity to calendar (missing months get NULL which we turn to 0)
calendar_with_activity AS (
    SELECT
        cc.customer_id,
        cc.month_start,
        COALESCE(ma.monthly_change, 0) AS monthly_change
    FROM customer_calendar cc
    LEFT JOIN monthly_activity ma
          ON  cc.customer_id = ma.customer_id
          AND cc.month_start  = ma.month_start
),

-- 7. compute running / cumulative balance for each customer, ordered by month
balances AS (
    SELECT
        customer_id,
        month_start,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM calendar_with_activity
)

-- 8. final result
SELECT
    customer_id,
    strftime('%Y-%m', month_start)                AS month,        -- ‘YYYY-MM’ format
    monthly_change                                AS monthly_change,
    closing_balance                               AS closing_balance
FROM balances
ORDER BY
    customer_id,
    month_start;