WITH monthly_user_net AS (   -- 1. net movement per user per calendar month
    SELECT
        customer_id,
        strftime('%Y-%m', "txn_date")       AS month,          -- e.g. 2020-01
        SUM(
            CASE 
                WHEN lower("txn_type") = 'deposit'      THEN  txn_amount   -- money in
                ELSE                                    -txn_amount        -- money out (treat all non-deposit as outflow)
            END
        ) AS net_change
    FROM customer_transactions
    GROUP BY
        customer_id,
        strftime('%Y-%m', "txn_date")
),

user_monthly_balance AS (    -- 2. running (cumulative) balance per user up to end of each month
    SELECT
        customer_id,
        month,
        SUM(net_change) OVER (
            PARTITION BY customer_id
            ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS balance
    FROM monthly_user_net
),

monthly_total_balance AS (   -- 3. total balance across all users at month-end
    SELECT
        month,
        SUM(
            CASE 
                WHEN balance < 0 THEN 0         -- replace negatives with 0
                ELSE balance
            END
        ) AS total_balance
    FROM user_monthly_balance
    GROUP BY month
),

shifted AS (                 -- 4. shift totals forward to represent “previous month” figure
    SELECT
        LEAD(month) OVER (ORDER BY month)              AS month,      -- current month
        total_balance                                  AS prev_month_total_balance
    FROM monthly_total_balance
)

-- 5. final output (exclude first month which only serves as baseline)
SELECT
    month,
    prev_month_total_balance AS total_balance_previous_month
FROM shifted
WHERE month IS NOT NULL      -- drops the very first month (baseline)
ORDER BY month;