WITH monthly_net AS (         -- 1. movement per customer each month
    SELECT
        customer_id,
        date("txn_date",'start of month')      AS month_start,
        SUM(
            CASE 
                WHEN lower("txn_type") = 'deposit'    THEN  txn_amount
                WHEN lower("txn_type") = 'withdrawal' THEN -txn_amount
                ELSE 0
            END
        ) AS net_change
    FROM customer_transactions
    GROUP BY customer_id,
             month_start
), 
cumulative_bal AS (           -- 2. running balance per customer up to each month
    SELECT
        customer_id,
        month_start,
        SUM(net_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS balance
    FROM monthly_net
),
month_totals AS (             -- 3. total balance across all customers (negatives floored at 0)
    SELECT
        month_start,
        SUM(CASE WHEN balance < 0 THEN 0 ELSE balance END) AS total_balance
    FROM cumulative_bal
    GROUP BY month_start
),
with_prev AS (                -- 4. bring forward previous-month total
    SELECT
        month_start,
        LAG(total_balance) OVER (ORDER BY month_start) AS prev_month_total
    FROM month_totals
)
-- 5. final output: exclude very first month (where no previous exists)
SELECT
    month_start AS month,
    prev_month_total AS total_balance
FROM with_prev
WHERE prev_month_total IS NOT NULL
ORDER BY month_start;