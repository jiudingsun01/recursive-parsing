WITH signed_txns AS (           /* give every transaction a sign */
    SELECT
        customer_id,
        DATE(txn_date)          AS txn_date,
        CASE WHEN LOWER(txn_type) = 'deposit'
             THEN  txn_amount          /* deposits add to balance   */
             ELSE -txn_amount          /* all other txn_types subtract */
        END                  AS amount
    FROM customer_transactions
),

/* 1. find each customer’s first & last transaction dates */
date_bounds AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_date,
        MAX(DATE(txn_date)) AS end_date
    FROM signed_txns
    GROUP BY customer_id
),

/* 2. build a complete day-by-day calendar for every customer */
dates AS (
    SELECT customer_id,
           start_date AS txn_date,
           end_date
    FROM date_bounds
    UNION ALL
    SELECT customer_id,
           DATE(txn_date,'+1 day'),
           end_date
    FROM dates
    WHERE DATE(txn_date,'+1 day') <= end_date
),

/* 3. daily net movement (can be 0 if no transactions that day) */
daily_amounts AS (
    SELECT
        customer_id,
        txn_date,
        SUM(amount) AS net_amount
    FROM signed_txns
    GROUP BY customer_id, txn_date
),

/* 4. attach every date to a net_amount and calculate running balance */
daily_balances AS (
    SELECT
        d.customer_id,
        d.txn_date,
        /* running total up to current day */
        SUM(COALESCE(da.net_amount,0))
          OVER (PARTITION BY d.customer_id
                ORDER BY d.txn_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS raw_balance
    FROM dates d
    LEFT JOIN daily_amounts da
      ON da.customer_id = d.customer_id
     AND da.txn_date     = d.txn_date
),

/* 5. turn any negative daily balance into zero */
adjusted_balances AS (
    SELECT
        customer_id,
        txn_date,
        CASE WHEN raw_balance < 0 THEN 0 ELSE raw_balance END AS balance
    FROM daily_balances
),

/* 6. highest daily balance each month per customer */
monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m',txn_date) AS month,
        MAX(balance)              AS max_daily_balance
    FROM adjusted_balances
    GROUP BY customer_id, month
),

/* 7. sum the per-customer monthly peaks to get the monthly total */
monthly_total AS (
    SELECT
        month,
        SUM(max_daily_balance) AS total_max_balance
    FROM monthly_max
    GROUP BY month
)

/* final result */
SELECT
    month,
    total_max_balance
FROM monthly_total
ORDER BY month;