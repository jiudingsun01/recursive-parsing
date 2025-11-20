WITH txn_sign AS (         -- 1.  give every transaction a signed amount
    SELECT
        customer_id,
        DATE(txn_date)                          AS txn_date,
        CASE WHEN txn_type = 'deposit'
             THEN  txn_amount                  -- deposits add to balance
             ELSE -txn_amount                  -- withdrawals lower balance
        END                                    AS amount
    FROM customer_transactions
),
date_bounds AS (          -- 2.  first and last transaction date for every customer
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_date,
        MAX(DATE(txn_date)) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),
/* 3. build one row per customer-day between first and last txn date  */
all_dates(customer_id, txn_date) AS (
    SELECT customer_id, start_date
    FROM   date_bounds
    UNION ALL
    SELECT
        ad.customer_id,
        DATE(ad.txn_date,'+1 day')
    FROM   all_dates  ad
    JOIN   date_bounds db
           ON ad.customer_id = db.customer_id
    WHERE  ad.txn_date < db.end_date
),
/* 4. net movement per day (0 if no transactions that day) */
daily_net AS (
    SELECT
        ad.customer_id,
        ad.txn_date,
        COALESCE(SUM(ts.amount),0) AS daily_net
    FROM   all_dates  ad
    LEFT   JOIN txn_sign ts
           ON  ts.customer_id = ad.customer_id
           AND ts.txn_date    = ad.txn_date
    GROUP  BY ad.customer_id, ad.txn_date
),
/* 5. running balance per day (negatives forced to zero)            */
daily_balance AS (
    SELECT
        customer_id,
        txn_date,
        MAX(0,
            SUM(daily_net)
            OVER (PARTITION BY customer_id
                  ORDER BY txn_date
                  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        ) AS daily_balance
    FROM   daily_net
),
/* 6. per-customer, per-month maximum daily balance                  */
monthly_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month,
        MAX(daily_balance)          AS max_balance
    FROM   daily_balance
    GROUP  BY customer_id, month
),
/* 7. monthly total of those maxima across all customers             */
monthly_total AS (
    SELECT
        month,
        SUM(max_balance) AS monthly_total
    FROM   monthly_max
    GROUP  BY month
)
SELECT
    month,
    ROUND(monthly_total,4) AS monthly_total
FROM   monthly_total
ORDER  BY month;