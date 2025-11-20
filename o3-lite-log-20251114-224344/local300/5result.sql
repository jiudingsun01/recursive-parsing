WITH RECURSIVE
/* 1.  Find the first and last transaction date for every customer */
customer_bounds AS (
    SELECT
        customer_id,
        DATE(MIN(txn_date)) AS min_date,
        DATE(MAX(txn_date)) AS max_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 2.  Build a complete calendar for every customer between those 2 dates */
date_series AS (
    /* anchor */
    SELECT
        customer_id,
        min_date AS calendar_date,
        max_date
    FROM customer_bounds
    UNION ALL
    /* recursion: add 1 day until max_date reached */
    SELECT
        customer_id,
        DATE(calendar_date,'+1 day'),
        max_date
    FROM date_series
    WHERE calendar_date < max_date
),

/* 3.  Give every transaction a signed amount (+ for deposits, – for withdrawals) */
signed_txns AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount
            WHEN LOWER(txn_type) = 'withdrawal'  THEN -txn_amount
            ELSE 0
        END AS amount
    FROM customer_transactions
),

/* 4.  For each customer-day, total the net amount that happened that day
        (0 for days with no transactions) */
daily_net AS (
    SELECT
        d.customer_id,
        d.calendar_date,
        COALESCE(SUM(s.amount),0) AS net_amount
    FROM date_series d
    LEFT JOIN signed_txns s
           ON s.customer_id = d.customer_id
          AND s.txn_date     = d.calendar_date
    GROUP BY d.customer_id, d.calendar_date
),

/* 5.  Create a running balance per customer.
        Any negative balance is replaced with 0. */
daily_balances AS (
    SELECT
        customer_id,
        calendar_date,
        CASE
            WHEN running_balance < 0 THEN 0
            ELSE running_balance
        END AS balance
    FROM (
        SELECT
            customer_id,
            calendar_date,
            SUM(net_amount) OVER (
                    PARTITION BY customer_id
                    ORDER BY calendar_date
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS running_balance
        FROM daily_net
    )
),

/* 6.  In each month, find the highest daily balance for every customer */
customer_monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', calendar_date) AS month,
        MAX(balance)                     AS max_daily_balance
    FROM daily_balances
    GROUP BY customer_id, month
),

/* 7.  Sum those customer maximums to get the monthly total */
monthly_totals AS (
    SELECT
        month,
        SUM(max_daily_balance) AS total_max_balance
    FROM customer_monthly_max
    GROUP BY month
)

/* 8.  Final answer */
SELECT
    month,
    total_max_balance
FROM monthly_totals
ORDER BY month;