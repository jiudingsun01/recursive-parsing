/* ----------------------------------------------------------
   1.  Aggregate each customer’s daily net cash-flow
       (deposits increase balance, withdrawals + purchases
        decrease it).
---------------------------------------------------------- */
WITH txn_daily AS (
    SELECT  customer_id,
            txn_date,
            SUM(CASE WHEN txn_type = 'deposit'
                     THEN txn_amount ELSE 0 END)              AS deposits,
            SUM(CASE WHEN txn_type IN ('withdrawal','purchase')
                     THEN txn_amount ELSE 0 END)              AS outflows
    FROM    customer_transactions
    GROUP BY customer_id, txn_date
),

/* ----------------------------------------------------------
   2.  Determine each customer’s overall activity window
---------------------------------------------------------- */
cust_range AS (
    SELECT  customer_id,
            MIN(txn_date) AS start_date,
            MAX(txn_date) AS end_date
    FROM    customer_transactions
    GROUP BY customer_id
),

/* ----------------------------------------------------------
   3.  Build a day-by-day calendar for every customer
---------------------------------------------------------- */
date_series AS (
    /* anchor row = first active day */
    SELECT  customer_id,
            start_date  AS txn_date
    FROM    cust_range
    UNION ALL
    /* recurse forward one day at a time until end_date */
    SELECT  ds.customer_id,
            DATE(ds.txn_date,'+1 day')
    FROM    date_series  AS ds
    JOIN    cust_range   AS cr
           ON cr.customer_id = ds.customer_id
          AND DATE(ds.txn_date,'+1 day') <= cr.end_date
),

/* ----------------------------------------------------------
   4.  Merge calendar with daily transactions
---------------------------------------------------------- */
daily_flow AS (
    SELECT  ds.customer_id,
            ds.txn_date,
            COALESCE(td.deposits ,0) AS deposits,
            COALESCE(td.outflows ,0) AS outflows
    FROM    date_series AS ds
    LEFT JOIN txn_daily AS td
           ON  td.customer_id = ds.customer_id
           AND td.txn_date    = ds.txn_date
),

/* ----------------------------------------------------------
   5.  Recursively carry forward balances day-by-day,
       capping any negative result to zero.
---------------------------------------------------------- */
daily_balance AS (
    /* first day uses only that day’s net movement */
    SELECT  df.customer_id,
            df.txn_date,
            CASE
                WHEN (df.deposits - df.outflows) < 0
                     THEN 0
                     ELSE (df.deposits - df.outflows)
            END AS balance
    FROM    daily_flow AS df
    JOIN    cust_range AS cr
           ON  cr.customer_id = df.customer_id
          AND cr.start_date   = df.txn_date

    UNION ALL

    /* each subsequent day starts from prior day’s (non-negative) balance */
    SELECT  df.customer_id,
            df.txn_date,
            CASE
                WHEN (pb.balance + df.deposits - df.outflows) < 0
                     THEN 0
                     ELSE (pb.balance + df.deposits - df.outflows)
            END AS balance
    FROM    daily_balance AS pb          -- previous-day balance
    JOIN    daily_flow    AS df
           ON  df.customer_id = pb.customer_id
          AND df.txn_date    = DATE(pb.txn_date,'+1 day')
),

/* ----------------------------------------------------------
   6.  For every customer & month, keep their highest
       daily balance observed in that month
---------------------------------------------------------- */
cust_monthly_max AS (
    SELECT  customer_id,
            SUBSTR(txn_date,1,7)                AS month_year,   -- 'YYYY-MM'
            MAX(balance)                       AS max_balance
    FROM    daily_balance
    GROUP BY customer_id, month_year
)

/* ----------------------------------------------------------
   7.  Sum the per-customer monthly maxima to get the
       total maximum balance per month
---------------------------------------------------------- */
SELECT  month_year,
        SUM(max_balance)  AS total_monthly_balance
FROM    cust_monthly_max
GROUP BY month_year
ORDER BY month_year;