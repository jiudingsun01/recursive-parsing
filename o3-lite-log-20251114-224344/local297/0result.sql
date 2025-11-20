WITH monthly_net AS (  -- 1. monthly net amount per customer & month
    SELECT
        customer_id,
        DATE("txn_date",'start of month')             AS month_start,
        SUM(CASE 
                WHEN txn_type = 'deposit'    THEN  txn_amount
                WHEN txn_type = 'withdrawal' THEN -txn_amount
                ELSE 0
            END)                                      AS net_amount
    FROM customer_transactions
    GROUP BY customer_id,
             DATE("txn_date",'start of month')
),
closing_balances AS (  -- 2. cumulative (closing) balance per customer & month
    SELECT
        customer_id,
        month_start,
        SUM(net_amount) OVER (PARTITION BY customer_id
                              ORDER BY month_start)   AS closing_balance
    FROM monthly_net
),
balances_with_lag AS (  -- 3. add previous month’s closing balance
    SELECT
        customer_id,
        month_start,
        closing_balance,
        LAG(closing_balance) OVER (PARTITION BY customer_id
                                   ORDER BY month_start) AS prev_balance
    FROM closing_balances
),
latest_month AS (       -- 4. keep only the most-recent month for every customer
    SELECT
        customer_id,
        closing_balance,
        COALESCE(prev_balance,0)                      AS prev_balance,
        ROW_NUMBER() OVER (PARTITION BY customer_id
                           ORDER BY month_start DESC) AS rn
    FROM balances_with_lag
)
SELECT
    ROUND(
        100.0 * SUM(
            CASE 
                WHEN (CASE 
                          WHEN prev_balance = 0 
                          THEN closing_balance * 100.0 
                          ELSE (closing_balance - prev_balance) * 100.0 / prev_balance 
                      END) > 5 
                THEN 1 ELSE 0 
            END
        ) / COUNT(*)
    ,4)                                                AS pct_customers_growth_gt_5
FROM latest_month
WHERE rn = 1;