WITH RECURSIVE
/* 1. give every transaction its correct sign */
signed_txns AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit' THEN  txn_amount   -- deposits add
            ELSE                              -txn_amount      -- others subtract
        END AS amount
    FROM customer_transactions
),

/* 2. find each customer’s overall date span */
cust_span AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_date,
        MAX(DATE(txn_date)) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3. generate every day in every customer’s span */
all_days(customer_id, day, end_day) AS (
    SELECT customer_id, start_date, end_date
    FROM cust_span
    UNION ALL
    SELECT customer_id,
           DATE(day, '+1 day'),
           end_day
    FROM all_days
    WHERE DATE(day, '+1 day') <= end_day
),

/* 4. daily signed amount (0 when no transaction that day) */
daily_amount AS (
    SELECT
        d.customer_id,
        d.day AS txn_date,
        IFNULL(SUM(s.amount), 0) AS amount
    FROM all_days d
    LEFT JOIN signed_txns s
           ON s.customer_id = d.customer_id
          AND s.txn_date    = d.day
    GROUP BY d.customer_id, d.day
),

/* 5. running cumulative balance per day */
daily_balance AS (
    SELECT
        customer_id,
        txn_date,
        SUM(amount) OVER (PARTITION BY customer_id
                          ORDER BY txn_date
                          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance
    FROM daily_amount
),

/* 6. 30-day rolling average balance */
rolling_30 AS (
    SELECT
        customer_id,
        txn_date,
        AVG(balance)  OVER (PARTITION BY customer_id
                            ORDER BY txn_date
                            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) AS avg_30,
        COUNT(*)      OVER (PARTITION BY customer_id
                            ORDER BY txn_date
                            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) AS cnt_30
    FROM daily_balance
),

/* 7. keep complete windows, floor negatives to zero */
valid_30 AS (
    SELECT
        customer_id,
        txn_date,
        CASE 
            WHEN avg_30 < 0 THEN 0
            ELSE avg_30
        END AS avg_30_balance
    FROM rolling_30
    WHERE cnt_30 = 30
),

/* 8. maximum 30-day avg for each customer & month */
monthly_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month,
        MAX(avg_30_balance) AS max_avg_30
    FROM valid_30
    GROUP BY customer_id, month
),

/* 9. identify each customer’s first transaction month (baseline) */
baseline AS (
    SELECT
        customer_id,
        strftime('%Y-%m', MIN(DATE(txn_date))) AS first_month
    FROM customer_transactions
    GROUP BY customer_id
),

/* 10. exclude baseline month rows */
filtered AS (
    SELECT
        m.month,
        m.max_avg_30
    FROM monthly_max m
    JOIN baseline  b
      ON m.customer_id = b.customer_id
    WHERE m.month <> b.first_month
)

/* 11. total the maximum 30-day averages across all customers per month */
SELECT
    month,
    ROUND(SUM(max_avg_30), 4) AS total_max_30_day_avg_balance
FROM filtered
GROUP BY month
ORDER BY month;