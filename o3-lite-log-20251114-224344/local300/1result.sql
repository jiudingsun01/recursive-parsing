WITH
/* 1.  Prepare the transactions with a signed amount (deposits +, withdrawals -) */
txn AS (
    SELECT
        customer_id,
        DATE(txn_date)        AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit'    THEN +txn_amount
            WHEN LOWER(txn_type) = 'withdrawal' THEN -txn_amount
            ELSE 0
        END                   AS signed_amount
    FROM customer_transactions
),

/* 2.  Find each customer’s first and last transaction dates */
date_bounds AS (
    SELECT
        customer_id,
        MIN(txn_date) AS min_date,
        MAX(txn_date) AS max_date
    FROM txn
    GROUP BY customer_id
),

/* 3.  Generate a complete calendar of dates for every customer        */
/*     (recursive CTE: one row per customer per day in their range)    */
all_dates AS (
    SELECT
        customer_id,
        min_date AS calendar_date,
        max_date
    FROM date_bounds
    UNION ALL
    SELECT
        customer_id,
        DATE(calendar_date, '+1 day'),
        max_date
    FROM all_dates
    WHERE calendar_date < max_date
),

/* 4.  Aggregate daily net transaction amounts (0 if no txn on the day) */
daily_flows AS (
    SELECT
        d.customer_id,
        d.calendar_date,
        IFNULL(SUM(t.signed_amount), 0) AS net_amount
    FROM all_dates d
    LEFT JOIN txn t
           ON t.customer_id = d.customer_id
          AND t.txn_date     = d.calendar_date
    GROUP BY
        d.customer_id,
        d.calendar_date
),

/* 5.  Calculate running balance per customer; negative balances become zero */
daily_balances AS (
    SELECT
        customer_id,
        calendar_date,
        CASE
            WHEN SUM(net_amount) OVER (
                     PARTITION BY customer_id
                     ORDER BY calendar_date
                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                 ) < 0
            THEN 0
            ELSE SUM(net_amount) OVER (
                     PARTITION BY customer_id
                     ORDER BY calendar_date
                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                 )
        END AS daily_balance
    FROM daily_flows
),

/* 6.  For each customer & month, take the maximum daily balance */
monthly_customer_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', calendar_date) AS month,
        MAX(daily_balance)               AS max_daily_balance
    FROM daily_balances
    GROUP BY
        customer_id,
        month
)

/* 7.  Sum customers’ monthly maxima to get the total per month */
SELECT
    month,
    ROUND(SUM(max_daily_balance), 4) AS total_max_daily_balance
FROM monthly_customer_max
GROUP BY month
ORDER BY month;