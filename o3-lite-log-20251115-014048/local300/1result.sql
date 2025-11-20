WITH
/* 1.  Net movement ( + for deposits, – for withdrawals/purchases ) per customer-day */
daily_txn AS (
    SELECT
        customer_id,
        date(txn_date)             AS txn_date,
        SUM(
            CASE
                WHEN LOWER(txn_type) = 'deposit'                  THEN  txn_amount
                WHEN LOWER(txn_type) IN ('withdrawal','purchase') THEN -txn_amount
                ELSE 0
            END
        )                         AS net_amount
    FROM customer_transactions
    GROUP BY customer_id,
             date(txn_date)
),

/* 2.  Earliest and latest dates for each customer                        */
cust_range AS (
    SELECT
        customer_id,
        MIN(date(txn_date)) AS start_date,
        MAX(date(txn_date)) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3.  Build day-by-day balances, carrying previous balance forward
        and flooring negatives to zero                                      */
balanced_days (customer_id, cal_date, end_date, balance) AS (
    -- anchor: first day
    SELECT
        cr.customer_id,
        cr.start_date                         AS cal_date,
        cr.end_date,
        MAX(0, COALESCE(dt.net_amount,0))     AS balance
    FROM cust_range cr
    LEFT JOIN daily_txn dt
           ON dt.customer_id = cr.customer_id
          AND dt.txn_date   = cr.start_date

    UNION ALL
    -- recursive step: next day
    SELECT
        bd.customer_id,
        date(bd.cal_date,'+1 day')            AS cal_date,
        bd.end_date,
        MAX(0,
            bd.balance +
            COALESCE(dt.net_amount,0) )       AS balance
    FROM balanced_days AS bd
    LEFT JOIN daily_txn dt
           ON dt.customer_id = bd.customer_id
          AND dt.txn_date   = date(bd.cal_date,'+1 day')
    WHERE bd.cal_date < bd.end_date
),

/* 4.  Highest daily balance each customer reaches within every month      */
monthly_customer_max AS (
    SELECT
        customer_id,
        substr(cal_date,1,7)           AS month_year,   -- format YYYY-MM
        MAX(balance)                   AS max_balance
    FROM balanced_days
    GROUP BY customer_id,
             month_year
)

/* 5.  Sum of customers’ monthly peak balances                             */
SELECT
    month_year,
    ROUND(SUM(max_balance),4) AS total_max_balance
FROM   monthly_customer_max
GROUP  BY month_year
ORDER  BY month_year;