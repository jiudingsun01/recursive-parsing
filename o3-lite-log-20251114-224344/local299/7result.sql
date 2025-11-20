/* -----------------------------------------------------------
   1.  Flag deposits as +amount and every other txn_type as –amount
------------------------------------------------------------ */
WITH signed_txns AS ( 
    SELECT 
        customer_id,
        DATE(txn_date)      AS txn_date,
        CASE WHEN txn_type = 'deposit' 
             THEN  txn_amount 
             ELSE -txn_amount 
        END                 AS signed_amount
    FROM customer_transactions
),

/* -----------------------------------------------------------
   2.  Collapse multiple transactions on the same day
------------------------------------------------------------ */
daily_movements AS (
    SELECT
        customer_id,
        txn_date,
        SUM(signed_amount)  AS net_change
    FROM signed_txns
    GROUP BY customer_id, txn_date
),

/* -----------------------------------------------------------
   3.  Daily running balance per customer
------------------------------------------------------------ */
running_balances AS (
    SELECT
        customer_id,
        txn_date,
        net_change,
        SUM(net_change) OVER (
            PARTITION BY customer_id
            ORDER BY txn_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                   AS running_balance
    FROM daily_movements
),

/* -----------------------------------------------------------
   4.  30-day rolling average balance + row counter
------------------------------------------------------------ */
window_metrics AS (
    SELECT
        customer_id,
        txn_date,
        running_balance,
        AVG(running_balance) OVER (
            PARTITION BY customer_id
            ORDER BY txn_date
            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
        )                                   AS avg_30day_balance,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY txn_date
        )                                   AS rn,
        strftime('%Y-%m', txn_date)         AS month_year
    FROM running_balances
),

/* -----------------------------------------------------------
   5.  Keep only rows that have ≥30 days of data
       & convert negative averages to zero
------------------------------------------------------------ */
daily_30day_avgs AS (
    SELECT
        customer_id,
        month_year,
        CASE 
            WHEN rn >= 30 
                 THEN CASE WHEN avg_30day_balance < 0 
                           THEN 0 
                           ELSE avg_30day_balance 
                      END
        END AS adj_avg_30day_balance
    FROM window_metrics
),

/* -----------------------------------------------------------
   6.  Maximum 30-day average balance for every customer/month
------------------------------------------------------------ */
monthly_customer_max AS (
    SELECT
        customer_id,
        month_year,
        MAX(adj_avg_30day_balance) AS max_30day_avg_balance
    FROM daily_30day_avgs
    GROUP BY customer_id, month_year
),

/* -----------------------------------------------------------
   7.  Identify each customer’s first (baseline) month
------------------------------------------------------------ */
customer_first_month AS (
    SELECT
        customer_id,
        MIN(strftime('%Y-%m', txn_date)) AS first_month
    FROM customer_transactions
    GROUP BY customer_id
),

/* -----------------------------------------------------------
   8.  Exclude the baseline month for every customer
------------------------------------------------------------ */
filtered_maxes AS (
    SELECT m.*
    FROM   monthly_customer_max AS m
    JOIN   customer_first_month AS f
           ON m.customer_id = f.customer_id
    WHERE  m.month_year <> f.first_month
),

/* -----------------------------------------------------------
   9.  Final result – sum the monthly maxima across customers
------------------------------------------------------------ */
final_monthly_totals AS (
    SELECT
        month_year,
        ROUND(SUM(max_30day_avg_balance), 4) AS total_max_30day_avg_balance
    FROM filtered_maxes
    GROUP BY month_year
    ORDER BY month_year
)

SELECT *
FROM   final_monthly_totals;