WITH RECURSIVE
/* 1. net change per customer per day (+deposit, –other) */
net_txns AS (
    SELECT
        "customer_id",
        DATE("txn_date")                    AS txn_date,
        SUM(CASE WHEN "txn_type" = 'deposit'
                 THEN  "txn_amount"
                 ELSE - "txn_amount"
            END)                           AS net_amount
    FROM   "customer_transactions"
    GROUP  BY "customer_id", DATE("txn_date")
),

/* 2. first and last txn date for every customer */
date_bounds AS (
    SELECT
        "customer_id",
        MIN(DATE("txn_date")) AS min_date,
        MAX(DATE("txn_date")) AS max_date
    FROM   "customer_transactions"
    GROUP  BY "customer_id"
),

/* 3. recursive calendar of every day for every customer */
calendar(customer_id, cal_date, max_date) AS (
    SELECT customer_id, min_date, max_date
    FROM   date_bounds
    UNION ALL
    SELECT customer_id,
           DATE(cal_date,'+1 day'),
           max_date
    FROM   calendar
    WHERE  cal_date < max_date
),

/* 4. daily net amounts (0 if no txn) */
daily_balances AS (
    SELECT
        c.customer_id,
        c.cal_date                           AS txn_date,
        COALESCE(n.net_amount,0)             AS net_amount
    FROM   calendar AS c
    LEFT   JOIN net_txns n
           ON n.customer_id = c.customer_id
          AND n.txn_date    = c.cal_date
),

/* 5. running balance */
running_balances AS (
    SELECT
        customer_id,
        txn_date,
        SUM(net_amount) OVER (
            PARTITION BY customer_id
            ORDER BY      txn_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS balance
    FROM daily_balances
),

/* 6. 30–day rolling average balance (need full 30 days; negatives→0) */
rolling_30 AS (
    SELECT
        customer_id,
        txn_date,
        CASE
            WHEN COUNT(*) OVER (
                     PARTITION BY customer_id
                     ORDER BY      txn_date
                     ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
                 ) = 30
            THEN MAX(        -- use MAX with 0 to floor negatives at 0
                 0,
                 AVG(balance) OVER (
                     PARTITION BY customer_id
                     ORDER BY      txn_date
                     ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
                 )
            )
            ELSE NULL
        END AS avg_30_day_balance
    FROM running_balances
),

/* 7. maximum rolling avg per month per customer */
monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', txn_date) AS month,
        MAX(avg_30_day_balance)     AS max_avg_30
    FROM   rolling_30
    WHERE  avg_30_day_balance IS NOT NULL
    GROUP  BY customer_id, STRFTIME('%Y-%m', txn_date)
),

/* 8. baseline (first) month per customer */
baseline_month AS (
    SELECT
        customer_id,
        MIN(month) AS first_month
    FROM   monthly_max
    GROUP  BY customer_id
),

/* 9. exclude baseline month and sum over customers per month */
monthly_totals AS (
    SELECT
        m.month,
        SUM(m.max_avg_30) AS total_max_30
    FROM   monthly_max  AS m
    JOIN   baseline_month AS b
           ON  b.customer_id = m.customer_id
    WHERE  m.month <> b.first_month
    GROUP  BY m.month
)

SELECT
    month,
    ROUND(total_max_30,4) AS summed_max_30_day_average_balance
FROM   monthly_totals
ORDER  BY month;