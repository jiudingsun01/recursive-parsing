WITH monthly_net AS (                -- 1. net amount per month (deposits – withdrawals)
    SELECT
        customer_id,
        DATE(SUBSTR(txn_date,1,7) || '-01')      AS month_start,          -- first day of month
        SUM(CASE
                WHEN LOWER(txn_type) = 'deposit'    THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal' THEN -txn_amount
                ELSE 0
            END)                                 AS net_amount
    FROM customer_transactions
    GROUP BY customer_id, month_start
),
closing_balances AS (                -- 2. running (closing) balance per customer
    SELECT
        customer_id,
        month_start,
        net_amount,
        SUM(net_amount) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
        )                             AS closing_balance
    FROM monthly_net
),
balances_with_prev AS (              -- 3. attach previous-month closing balance
    SELECT
        customer_id,
        month_start,
        closing_balance,
        LAG(closing_balance) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
        )                             AS prev_balance
    FROM closing_balances
),
recent AS (                          -- 4. compute growth rate & keep most-recent month
    SELECT
        customer_id,
        month_start,
        closing_balance,
        COALESCE(prev_balance,0)                      AS prev_balance,
        CASE
            WHEN COALESCE(prev_balance,0)=0
                 THEN closing_balance * 100.0         -- if previous balance = 0
            ELSE (closing_balance-prev_balance)
                   * 100.0 / prev_balance             -- standard growth formula
        END                                           AS growth_rate,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY month_start DESC
        )                                             AS rn
    FROM balances_with_prev
)
-- 5. percentage of customers whose latest month grows > 5 %
SELECT
    ROUND(
        100.0 * SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END)
        / COUNT(*)
    , 4) AS percentage_customers_growth_gt_5
FROM recent
WHERE rn = 1;