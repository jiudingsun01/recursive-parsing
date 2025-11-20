WITH RECURSIVE
/* 1. Determine each customer’s activity window */
customer_bounds AS (
    SELECT  "customer_id",
            MIN("txn_date") AS start_date,
            MAX("txn_date") AS end_date
    FROM    "customer_transactions"
    GROUP BY "customer_id"
),
/* 2. Build a complete daily calendar for every customer between their first and last txn */
calendar(customer_id, calendar_date, end_date) AS (
    SELECT  customer_id,
            start_date,
            end_date
    FROM    customer_bounds
    UNION ALL
    SELECT  customer_id,
            DATE(calendar_date, '+1 day'),
            end_date
    FROM    calendar
    WHERE   calendar_date < end_date
),
/* 3. Net change ( + for deposits, – for withdrawals & purchases ) per customer-day */
daily_net AS (
    SELECT  customer_id,
            txn_date            AS calendar_date,
            SUM(CASE 
                    WHEN txn_type = 'deposit'     THEN  txn_amount
                    WHEN txn_type IN ('withdrawal','purchase') THEN -txn_amount
                    ELSE 0
                END)             AS net_change
    FROM    "customer_transactions"
    GROUP BY customer_id, txn_date
),
/* 4. Merge calendar with daily net changes (fill missing days with 0) */
daily_balances AS (
    SELECT  c.customer_id,
            c.calendar_date,
            COALESCE(d.net_change,0) AS net_change
    FROM    calendar c
    LEFT JOIN daily_net d
           ON d.customer_id  = c.customer_id
          AND d.calendar_date = c.calendar_date
),
/* 5. Cumulative balance per day, then floor at zero */
running_balances AS (
    SELECT  customer_id,
            calendar_date,
            SUM(net_change) OVER (
                PARTITION BY customer_id
                ORDER BY calendar_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS balance_raw
    FROM    daily_balances
),
daily_balances_capped AS (
    SELECT  customer_id,
            calendar_date,
            CASE WHEN balance_raw < 0 THEN 0 ELSE balance_raw END AS daily_balance
    FROM    running_balances
),
/* 6. Maximum daily balance per customer per month */
max_monthly_balance AS (
    SELECT  STRFTIME('%Y-%m', calendar_date)      AS month,
            customer_id,
            MAX(daily_balance)                    AS monthly_max_balance
    FROM    daily_balances_capped
    GROUP BY month, customer_id
),
/* 7. Sum of customers’ monthly maximum balances */
monthly_total AS (
    SELECT  month,
            SUM(monthly_max_balance) AS total_monthly_max_balance
    FROM    max_monthly_balance
    GROUP BY month
)
SELECT  month,
        total_monthly_max_balance
FROM    monthly_total
ORDER BY month;