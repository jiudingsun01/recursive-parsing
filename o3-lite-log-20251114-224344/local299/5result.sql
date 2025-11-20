WITH
/* 1.  One row per transaction with signed amount                    */
trans AS (
    SELECT
        "customer_id",
        DATE("txn_date")                          AS txn_date,
        CASE 
            WHEN LOWER("txn_type") = 'deposit'
            THEN  "txn_amount"                    /* deposits add  */
            ELSE - "txn_amount"                   /* all others subtract */
        END                                       AS signed_amt
    FROM   "customer_transactions"
),

/* 2.  Determine each customer’s overall date span                   */
date_bounds AS (
    SELECT
        customer_id,
        MIN(txn_date)  AS start_date,
        MAX(txn_date)  AS end_date
    FROM   trans
    GROUP  BY customer_id
),

/* 3.  Build a complete calendar (one row per customer-day)          */
dates(customer_id, cal_date, end_date) AS (
    SELECT customer_id, start_date, end_date
    FROM   date_bounds
    UNION ALL
    SELECT customer_id,
           DATE(cal_date,'+1 day'),
           end_date
    FROM   dates
    WHERE  DATE(cal_date,'+1 day') <= end_date
),

/* 4.  Net movement per customer-day (0 if no txn that day)          */
daily_net AS (
    SELECT
        d.customer_id,
        d.cal_date                       AS txn_date,
        COALESCE(SUM(t.signed_amt),0)    AS net_amt
    FROM   dates d
    LEFT   JOIN trans t
           ON  t.customer_id = d.customer_id
           AND t.txn_date    = d.cal_date
    GROUP  BY d.customer_id,
             d.cal_date
),

/* 5.  Running balance                                               */
running_bal AS (
    SELECT
        dn.customer_id,
        dn.txn_date,
        SUM(dn.net_amt)
            OVER (PARTITION BY dn.customer_id
                  ORDER BY       dn.txn_date
                  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)   AS balance
    FROM   daily_net dn
),

/* 6.  30-day rolling average balance                                */
rolling_avg AS (
    SELECT
        rb.customer_id,
        rb.txn_date,
        AVG(rb.balance)
            OVER (PARTITION BY rb.customer_id
                  ORDER BY       rb.txn_date
                  ROWS BETWEEN 29 PRECEDING AND CURRENT ROW)          AS avg_30
    FROM   running_bal rb
),

/* 7.  Each customer’s baseline month (first month of activity)      */
baseline AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', MIN(txn_date))  AS baseline_month
    FROM   running_bal
    GROUP  BY customer_id
),

/* 8.  Valid daily rows:  ≥30 days history, non-baseline months       */
valid_daily AS (
    SELECT
        ra.customer_id,
        ra.txn_date,
        STRFTIME('%Y-%m', ra.txn_date)            AS month,
        CASE
            WHEN ra.avg_30 < 0 THEN 0.0           /* negative averages treated as 0 */
            ELSE ra.avg_30
        END                                       AS adj_avg_30
    FROM   rolling_avg ra
    JOIN   baseline    b
           ON ra.customer_id = b.customer_id
    WHERE  ra.avg_30 IS NOT NULL                  /* ensures full 30-day window   */
       AND STRFTIME('%Y-%m', ra.txn_date) <> b.baseline_month
),

/* 9.  Max 30-day avg balance per customer & month                   */
monthly_max AS (
    SELECT
        customer_id,
        month,
        MAX(adj_avg_30)  AS max_30_day_avg
    FROM   valid_daily
    GROUP  BY customer_id,
             month
)

/* 10. Sum these maxima across all customers for each month          */
SELECT
    month                                 AS month_year,
    ROUND(SUM(max_30_day_avg), 4)         AS summed_max_30_day_avg_balance
FROM   monthly_max
GROUP  BY month
ORDER  BY month;