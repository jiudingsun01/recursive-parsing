WITH RECURSIVE
/* 1.  Apply the correct sign to every transaction amount                   */
signed_txns AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN txn_type = 'deposit'                     THEN  txn_amount   -- money in
            WHEN txn_type IN ('withdrawal','purchase')    THEN -txn_amount   -- money out
            ELSE 0
        END AS signed_amount
    FROM customer_transactions
),

/* 2.  Earliest and latest transaction dates for each customer              */
cust_bounds AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS min_date,
        MAX(DATE(txn_date)) AS max_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3.  Generate a complete daily calendar for every customer                */
day_series(customer_id, txn_date) AS (
    SELECT customer_id, min_date
    FROM   cust_bounds
    UNION ALL
    SELECT customer_id, DATE(txn_date, '+1 day')
    FROM   day_series
    JOIN   cust_bounds USING (customer_id)
    WHERE  txn_date < cust_bounds.max_date
),

/* 4.  Net movement (could be zero) on every calendar day                   */
daily_net AS (
    SELECT
        ds.customer_id,
        ds.txn_date,
        COALESCE(SUM(st.signed_amount), 0) AS net_amount
    FROM day_series ds
    LEFT JOIN signed_txns st
           ON st.customer_id = ds.customer_id
          AND st.txn_date    = ds.txn_date
    GROUP BY ds.customer_id, ds.txn_date
),

/* 5.  Running balance, floored at zero every day                           */
running_bal AS (
    SELECT
        customer_id,
        txn_date,
        CASE
            WHEN cum_balance < 0 THEN 0
            ELSE cum_balance
        END AS daily_balance
    FROM (
        SELECT
            customer_id,
            txn_date,
            SUM(net_amount) OVER (
                PARTITION BY customer_id
                ORDER BY txn_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS cum_balance
        FROM daily_net
    )
),

/* 6.  Highest daily balance per customer per month                         */
cust_monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', txn_date) AS month_year,
        MAX(daily_balance)          AS max_daily_balance
    FROM running_bal
    GROUP BY customer_id, month_year
),

/* 7.  Sum of those maxima across all customers for each month              */
monthly_totals AS (
    SELECT
        month_year,
        SUM(max_daily_balance) AS total_max_daily_balance
    FROM cust_monthly_max
    GROUP BY month_year
)

SELECT
    month_year,
    total_max_daily_balance
FROM monthly_totals
ORDER BY month_year;