WITH
-- 1. find the overall minimum and maximum months in the data
date_bounds AS (
    SELECT
        date(min(txn_date), 'start of month')  AS min_month,
        date(max(txn_date), 'start of month')  AS max_month
    FROM customer_transactions
),
-- 2. build a month-by-month calendar covering the whole period
months(month_start) AS (
    SELECT min_month
    FROM   date_bounds
    UNION ALL
    SELECT date(month_start, '+1 month')
    FROM   months, date_bounds
    WHERE  month_start < max_month
),
-- 3. list of every customer
customers AS (
    SELECT DISTINCT customer_id
    FROM   customer_transactions
),
-- 4. every customer – every month grid
customer_months AS (
    SELECT
        c.customer_id,
        m.month_start
    FROM customers c
    CROSS JOIN months  m
),
-- 5. net movement (deposit = +, everything else = –) per customer per month
monthly_moves AS (
    SELECT
        customer_id,
        date(txn_date, 'start of month')          AS month_start,
        SUM(CASE WHEN txn_type = 'deposit'
                 THEN txn_amount
                 ELSE -txn_amount
            END)                                 AS monthly_change
    FROM   customer_transactions
    GROUP  BY customer_id, month_start
)
-- 6. final report: monthly change + cumulative (closing) balance
SELECT
    cm.customer_id,
    cm.month_start                               AS month_end,          -- month (first day shown)
    COALESCE(mm.monthly_change, 0)               AS monthly_change,
    SUM( COALESCE(mm.monthly_change, 0) )
        OVER (PARTITION BY cm.customer_id
              ORDER BY cm.month_start)           AS closing_balance
FROM  customer_months cm
LEFT JOIN monthly_moves mm
       ON cm.customer_id = mm.customer_id
      AND cm.month_start = mm.month_start
ORDER BY cm.customer_id,
         cm.month_start;