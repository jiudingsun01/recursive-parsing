WITH
-- 1.  Tag every transaction with its signed impact on balance
txn_signed AS (
    SELECT
        customer_id,
        DATE("txn_date")                         AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount   -- money in
            ELSE                                    -txn_amount    -- money out (withdraw, purchase, etc.)
        END                                       AS amount
    FROM customer_transactions
),

-- 2.  List every distinct calendar month found in the data
months AS (
    SELECT DISTINCT
           DATE(strftime('%Y-%m-01', txn_date)) AS month_start      -- first day of each month
    FROM   customer_transactions
),

-- 3.  For every month-start, work out each customer’s cumulative balance
--     *before* that day (i.e. up to but not including that date),
--     converting any negative balances to zero, then sum across customers.
balance_per_month AS (
    SELECT
        m.month_start,
        (
          SELECT SUM( CASE WHEN bal < 0 THEN 0 ELSE bal END )
          FROM   (
                    SELECT   customer_id,
                             SUM(amount) AS bal
                    FROM     txn_signed
                    WHERE    txn_date < m.month_start         -- balance as at start of month
                    GROUP BY customer_id
                  )
        ) AS total_balance
    FROM   months m
),

-- 4.  Shift the monthly totals forward one month so that each row shows
--     the *previous* month’s total balance.  The first month becomes the
--     baseline only and is therefore excluded.
shifted AS (
    SELECT
        month_start,
        LAG(total_balance) OVER (ORDER BY month_start) AS prev_month_total_balance
    FROM   balance_per_month
)

-- 5.  Return the required result set (exclude the very first month)
SELECT
    month_start              AS month,
    prev_month_total_balance AS total_balance_previous_month
FROM   shifted
WHERE  prev_month_total_balance IS NOT NULL
ORDER  BY month_start;