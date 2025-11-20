WITH
/*-------------------------------------------------
1.  Daily net amount for each customer
--------------------------------------------------*/
daily_txn AS (
    SELECT
        customer_id,
        DATE(txn_date)                                    AS txn_date,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit' 
                THEN  txn_amount                 -- deposits add
                ELSE -txn_amount                 -- every-thing else subtracts
            END
        )                                               AS net_amount
    FROM customer_transactions
    GROUP BY customer_id,
             DATE(txn_date)
),

/*-------------------------------------------------
2.  First and last transaction dates per customer
--------------------------------------------------*/
customer_range AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_date,
        MAX(DATE(txn_date)) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),

/*-------------------------------------------------
3.  One row per customer per calendar day
--------------------------------------------------*/
all_dates(customer_id, txn_date, end_date) AS (
    SELECT  customer_id,
            start_date,
            end_date
    FROM    customer_range
    UNION ALL
    SELECT  customer_id,
            DATE(txn_date,'+1 day'),
            end_date
    FROM    all_dates
    WHERE   DATE(txn_date,'+1 day') <= end_date
),

/*-------------------------------------------------
4.  Attach daily net amounts (missing days → 0)
--------------------------------------------------*/
daily_balances AS (
    SELECT
        ad.customer_id,
        ad.txn_date,
        COALESCE(dt.net_amount,0) AS net_amount
    FROM   all_dates  ad
    LEFT   JOIN daily_txn dt
           ON  dt.customer_id = ad.customer_id
           AND dt.txn_date    = ad.txn_date
),

/*-------------------------------------------------
5.  Running (cumulative) balance per day
--------------------------------------------------*/
running_balances AS (
    SELECT
        customer_id,
        txn_date,
        SUM(net_amount) OVER (
            PARTITION BY customer_id
            ORDER BY     txn_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                       AS balance,
        ROW_NUMBER()  OVER (
            PARTITION BY customer_id
            ORDER BY     txn_date
        )                                       AS rn
    FROM daily_balances
),

/*-------------------------------------------------
6.  30-day rolling average balance  
    – only after 30 days
    – negative averages clipped to 0
--------------------------------------------------*/
rolling_30 AS (
    SELECT
        customer_id,
        txn_date,
        rn,
        CASE 
            WHEN rn >= 30
            THEN CASE 
                     WHEN AVG(balance) OVER (
                              PARTITION BY customer_id
                              ORDER BY     txn_date
                              ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
                  ) < 0
                     THEN 0
                     ELSE AVG(balance) OVER (
                              PARTITION BY customer_id
                              ORDER BY     txn_date
                              ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
                  )
                 END
            ELSE NULL
        END                                    AS avg_30_bal
    FROM running_balances
),

/*-------------------------------------------------
7.  Maximum 30-day average per customer & month
--------------------------------------------------*/
monthly_customer_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date)  AS month_yr,
        MAX(avg_30_bal)              AS max_30_avg_bal
    FROM rolling_30
    GROUP BY customer_id,
             strftime('%Y-%m', txn_date)
),

/*-------------------------------------------------
8.  Identify each customer's baseline month
--------------------------------------------------*/
baseline_month AS (
    SELECT
        customer_id,
        MIN(strftime('%Y-%m', txn_date)) AS first_month
    FROM customer_transactions
    GROUP BY customer_id
),

/*-------------------------------------------------
9.  Remove baseline month from consideration
--------------------------------------------------*/
usable_monthly_max AS (
    SELECT m.*
    FROM   monthly_customer_max m
    JOIN   baseline_month       b
           ON m.customer_id = b.customer_id
    WHERE  m.month_yr <> b.first_month
       AND m.max_30_avg_bal IS NOT NULL
),

/*-------------------------------------------------
10. Sum the monthly maxima across all customers
--------------------------------------------------*/
final_monthly_totals AS (
    SELECT
        month_yr,
        ROUND(SUM(max_30_avg_bal),4) AS summed_max_30_day_avg_balance
    FROM usable_monthly_max
    GROUP BY month_yr
)

SELECT *
FROM   final_monthly_totals
ORDER BY month_yr;