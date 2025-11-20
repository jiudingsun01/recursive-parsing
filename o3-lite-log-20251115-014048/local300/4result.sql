WITH
/* 1. Earliest and latest transaction dates for each customer */
cust_dates AS (
    SELECT  "customer_id",
            MIN("txn_date") AS start_date,
            MAX("txn_date") AS end_date
    FROM    "customer_transactions"
    GROUP BY "customer_id"
),

/* 2. Continuous date series for every customer between their start and end dates */
date_series (customer_id , txn_date) AS (
    SELECT  customer_id,
            start_date
    FROM    cust_dates
    UNION ALL
    SELECT  ds.customer_id,
            DATE(ds.txn_date , '+1 day')
    FROM    date_series  AS ds
            JOIN cust_dates AS cd
              ON cd."customer_id" = ds."customer_id"
    WHERE   DATE(ds.txn_date , '+1 day') <= cd.end_date
),

/* 3. Net change on each calendar day (deposit = +, withdrawal = – , others = 0) */
daily_net AS (
    SELECT  "customer_id",
            "txn_date",
            SUM(
                CASE
                    WHEN "txn_type" = 'deposit'    THEN  "txn_amount"
                    WHEN "txn_type" = 'withdrawal' THEN - "txn_amount"
                    ELSE 0
                END
            ) AS net_change
    FROM    "customer_transactions"
    GROUP BY "customer_id", "txn_date"
),

/* 4. Merge full calendar with daily net movement; fill missing days with 0 change */
all_days AS (
    SELECT  ds.customer_id,
            ds.txn_date,
            COALESCE(dn.net_change , 0) AS net_change
    FROM    date_series ds
            LEFT JOIN daily_net dn
                   ON dn."customer_id" = ds.customer_id
                  AND dn."txn_date"    = ds.txn_date
),

/* 5. Recursively build daily running balances, never allowing negatives */
recursive_balance AS (
    /* Anchor – first day for each customer */
    SELECT  ad.customer_id,
            ad.txn_date,
            ad.net_change,
            CASE 
                WHEN ad.net_change < 0 THEN 0
                ELSE ad.net_change
            END AS balance
    FROM    all_days ad
            JOIN cust_dates cd
              ON cd.customer_id = ad.customer_id
             AND cd.start_date  = ad.txn_date

    UNION ALL

    /* Recursive step – subsequent days */
    SELECT  ad.customer_id,
            ad.txn_date,
            ad.net_change,
            CASE
                WHEN rb.balance + ad.net_change < 0
                THEN 0
                ELSE rb.balance + ad.net_change
            END AS balance
    FROM    all_days          ad
            JOIN recursive_balance rb
                 ON rb.customer_id = ad.customer_id
                AND ad.txn_date    = DATE(rb.txn_date , '+1 day')
),

/* 6. For every month, find the maximum daily balance each customer held */
month_max AS (
    SELECT  customer_id,
            SUBSTR(txn_date , 1 , 7)          AS year_month,  -- format YYYY-MM
            MAX(balance)                      AS max_daily_balance
    FROM    recursive_balance
    GROUP BY customer_id , year_month
),

/* 7. Sum those customer-level monthly maxima to get the total per month */
monthly_totals AS (
    SELECT  year_month,
            SUM(max_daily_balance) AS total_max_balance
    FROM    month_max
    GROUP BY year_month
)

SELECT  year_month,
        total_max_balance
FROM    monthly_totals
ORDER BY year_month;