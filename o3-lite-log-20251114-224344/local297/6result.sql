WITH monthly_net AS (
    /* 1.  Net amount (deposits-withdrawals) for each customer and month
          – month is normalised to the first day of the month            */
    SELECT
        customer_id,
        DATE( substr(txn_date,1,7) || '-01')                    AS month_start,
        SUM(
            CASE 
                WHEN txn_type = 'deposit'      THEN  txn_amount           -- deposits +
                WHEN txn_type = 'withdrawal'   THEN -txn_amount           -- withdrawals –
                ELSE 0
            END
        )                                                      AS net_amount
    FROM customer_transactions
    GROUP BY customer_id, month_start
),

closing_balance AS (
    /* 2.  Cumulative closing balance at the end of every month          */
    SELECT
        customer_id,
        month_start,
        net_amount,
        SUM(net_amount) OVER (
            PARTITION BY customer_id 
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                       AS closing_balance
    FROM monthly_net
),

growth_prep AS (
    /* 3.  Closing balance of the current and previous month             */
    SELECT
        customer_id,
        month_start,
        closing_balance,
        LAG(closing_balance) OVER (
            PARTITION BY customer_id 
            ORDER BY month_start
        )                                                       AS prev_balance
    FROM closing_balance
),

latest_growth AS (
    /* 4.  Most recent month per customer with its growth rate           */
    SELECT
        customer_id,
        closing_balance,
        prev_balance,
        CASE
            WHEN prev_balance IS NULL OR prev_balance = 0
                 THEN closing_balance * 100.0
            ELSE (closing_balance - prev_balance) * 100.0 / prev_balance
        END                                                    AS growth_rate,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id 
            ORDER BY month_start DESC
        )                                                      AS rn
    FROM growth_prep
)

-- 5.  Overall percentage of customers whose latest month > 5 % growth
SELECT
    ROUND(
        100.0 * SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END) 
        / COUNT(*),
        4
    ) AS pct_customers_growth_gt_5
FROM latest_growth
WHERE rn = 1;