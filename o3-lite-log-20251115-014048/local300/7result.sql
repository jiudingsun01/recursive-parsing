WITH
/* 1. Find each customer’s first and last transaction dates */
customer_ranges AS (
    SELECT
        customer_id,
        MIN(txn_date) AS start_date,
        MAX(txn_date) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 2. Generate every calendar day for every customer
      between their first and last transaction dates          */
all_dates AS (
    SELECT
        customer_id,
        start_date AS txn_date
    FROM customer_ranges
    UNION ALL
    SELECT
        ad.customer_id,
        DATE(ad.txn_date, '+1 day')
    FROM all_dates AS ad
    JOIN customer_ranges cr
      ON cr.customer_id = ad.customer_id
    WHERE ad.txn_date < cr.end_date
),

/* 3. Give each transaction its signed amount (+ for deposits,
      – for withdrawals and purchases)                        */
txn_signed AS (
    SELECT
        customer_id,
        txn_date,
        CASE
            WHEN txn_type = 'deposit'                      THEN  txn_amount
            WHEN txn_type IN ('withdrawal','purchase')     THEN -txn_amount
            ELSE 0
        END AS amount
    FROM customer_transactions
),

/* 4. Net change per customer-day (0 when no transactions)    */
daily_net AS (
    SELECT
        customer_id,
        txn_date,
        SUM(amount) AS net_change
    FROM txn_signed
    GROUP BY customer_id, txn_date
),

/* 5. Running (cumulative) balance for every calendar day,
      carrying forward the previous day’s balance and
      treating negatives as zero                              */
daily_balances AS (
    SELECT
        d.customer_id,
        d.txn_date,
        CASE
            WHEN running_bal < 0 THEN 0
            ELSE running_bal
        END AS balance
    FROM (
        SELECT
            ad.customer_id,
            ad.txn_date,
            SUM(COALESCE(dn.net_change,0))
              OVER (PARTITION BY ad.customer_id
                    ORDER BY ad.txn_date
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_bal
        FROM all_dates  ad
        LEFT JOIN daily_net dn
               ON dn.customer_id = ad.customer_id
              AND dn.txn_date   = ad.txn_date
    ) d
),

/* 6. Highest balance each customer reaches within each month */
monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', txn_date) AS month,
        MAX(balance) AS max_daily_balance
    FROM daily_balances
    GROUP BY customer_id, month
)

/* 7. Monthly total of those customer-level peaks             */
SELECT
    month,
    SUM(max_daily_balance) AS total_max_balance
FROM monthly_max
GROUP BY month
ORDER BY month;