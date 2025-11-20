WITH
/* 1. Net movement per customer per calendar day                    */
daily_net AS (
    SELECT
        "customer_id",
        DATE("txn_date") AS txn_date,
        SUM(
            CASE 
                WHEN LOWER("txn_type") = 'deposit' 
                    THEN  txn_amount          -- deposits add
                ELSE -txn_amount              -- any other type subtracts
            END
        ) AS net_amount
    FROM   "customer_transactions"
    GROUP  BY "customer_id", DATE("txn_date")
),

/* 2. Running (cumulative) balance at the close of each day         */
running_balance AS (
    SELECT
        customer_id,
        txn_date,
        SUM(net_amount) 
          OVER (PARTITION BY customer_id 
                ORDER BY txn_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance
    FROM   daily_net
),

/* 3. 30-day rolling average of daily balances (needs 30 days)      */
rolling_30d AS (
    SELECT
        customer_id,
        txn_date,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY txn_date) AS rn,
        AVG(balance) 
          OVER (PARTITION BY customer_id 
                ORDER BY txn_date
                ROWS BETWEEN 29 PRECEDING AND CURRENT ROW)           AS raw_avg
    FROM   running_balance
),

/* 4. Keep rows having ≥30 days of data and zero-out negative avgs  */
clean_rolling AS (
    SELECT
        customer_id,
        txn_date,
        CASE 
            WHEN raw_avg < 0 THEN 0 
            ELSE raw_avg 
        END AS avg_30d
    FROM   rolling_30d
    WHERE  rn >= 30
),

/* 5. Maximum 30-day average balance for every customer & month     */
monthly_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', txn_date) AS year_month,
        MAX(avg_30d)               AS max_avg_30d
    FROM   clean_rolling
    GROUP  BY customer_id, year_month
),

/* 6. First month for each customer (baseline)                      */
first_month AS (
    SELECT 
        customer_id,
        MIN(year_month) AS first_year_month
    FROM   monthly_max
    GROUP  BY customer_id
),

/* 7. Remove each customer’s baseline month                         */
non_baseline AS (
    SELECT  m.*
    FROM    monthly_max m
    LEFT JOIN first_month f
           ON m.customer_id = f.customer_id
    WHERE   m.year_month <> f.first_year_month
),

/* 8. Calendar of all months present in the raw data                */
all_months AS (
    SELECT DISTINCT STRFTIME('%Y-%m', txn_date) AS year_month
    FROM   "customer_transactions"
)

/* 9. Final monthly totals (use 0 when no customer contributes)     */
SELECT
    a.year_month,
    ROUND(COALESCE(SUM(n.max_avg_30d), 0), 4) AS total_max_30d
FROM        all_months a
LEFT  JOIN  non_baseline n
       ON   a.year_month = n.year_month
GROUP  BY   a.year_month
ORDER  BY   a.year_month;