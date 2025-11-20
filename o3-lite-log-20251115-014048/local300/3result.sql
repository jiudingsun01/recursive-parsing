/* -------------------------------------------------------------
   1.  Work out each customer’s net movement per calendar day  
       (deposit = +amount, withdrawal / purchase = –amount)
---------------------------------------------------------------- */
WITH daily_net AS (
    SELECT
        customer_id,
        DATE(txn_date)                        AS dt,
        SUM(
            CASE 
                WHEN txn_type = 'deposit'     THEN  txn_amount      -- money in
                ELSE                                -txn_amount     -- money out
            END
        )                                     AS net_amount
    FROM customer_transactions
    GROUP BY customer_id, dt
),

/* -------------------------------------------------------------
   2.  Find every customer’s first and last transaction date
---------------------------------------------------------------- */
customer_bounds AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_dt,
        MAX(DATE(txn_date)) AS end_dt
    FROM customer_transactions
    GROUP BY customer_id
),

/* -------------------------------------------------------------
   3.  Generate a complete calendar of dates for every customer
---------------------------------------------------------------- */
date_series AS (
    SELECT
        customer_id,
        start_dt       AS dt,
        end_dt
    FROM customer_bounds
    UNION ALL
    SELECT
        customer_id,
        DATE(dt,'+1 day'),
        end_dt
    FROM date_series
    WHERE dt < end_dt
),

/* -------------------------------------------------------------
   4.  Combine the calendars with the daily net movements
---------------------------------------------------------------- */
all_days AS (
    SELECT
        ds.customer_id,
        ds.dt,
        COALESCE(dn.net_amount,0) AS net_amount
    FROM date_series AS ds
    LEFT JOIN daily_net AS dn
           ON dn.customer_id = ds.customer_id
          AND dn.dt          = ds.dt
),

/* -------------------------------------------------------------
   5.  Build running balances, flooring negatives at zero
---------------------------------------------------------------- */
running_balances AS (
    SELECT
        customer_id,
        dt,
        CASE
            WHEN cum_balance < 0 THEN 0
            ELSE cum_balance
        END AS daily_balance
    FROM (
        SELECT
            customer_id,
            dt,
            SUM(net_amount) 
                OVER (PARTITION BY customer_id 
                      ORDER BY dt 
                      ROWS BETWEEN UNBOUNDED PRECEDING 
                               AND CURRENT ROW) AS cum_balance
        FROM all_days
    )
),

/* -------------------------------------------------------------
   6.  Per customer & month – take the highest daily balance
---------------------------------------------------------------- */
monthly_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m',dt)  AS month,
        MAX(daily_balance)    AS max_daily_balance
    FROM running_balances
    GROUP BY customer_id, month
)

/* -------------------------------------------------------------
   7.  Sum those peaks across all customers for each month
---------------------------------------------------------------- */
SELECT
    month,
    ROUND(SUM(max_daily_balance),4) AS total_max_balance
FROM monthly_max
GROUP BY month
ORDER BY month;