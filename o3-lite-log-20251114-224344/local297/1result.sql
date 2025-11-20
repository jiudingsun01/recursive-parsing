WITH monthly_net AS (
    /* 1.  Net amount (deposits – withdrawals) for the first day of each month */
    SELECT
        customer_id,
        DATE(substr(txn_date,1,7) || '-01')         AS month_start,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount          -- deposits  +
                ELSE                                   -txn_amount             -- withdrawals –
            END
        )                                            AS net_amount
    FROM customer_transactions
    GROUP BY
        customer_id,
        DATE(substr(txn_date,1,7) || '-01')
),
closing_balance AS (
    /* 2.  Running (cumulative) closing balance per customer */
    SELECT
        customer_id,
        month_start,
        net_amount,
        SUM(net_amount) OVER (
            PARTITION BY customer_id 
            ORDER BY     month_start
        )                                             AS closing_balance
    FROM monthly_net
),
latest_vs_prev AS (
    /* 3.  Add previous-month balance for growth-rate calculation */
    SELECT
        customer_id,
        month_start,
        closing_balance                                AS cur_bal,
        LAG(closing_balance) OVER (
            PARTITION BY customer_id 
            ORDER BY     month_start
        )                                              AS prev_bal
    FROM closing_balance
),
most_recent AS (
    /* 4.  Keep only the most recent month for every customer */
    SELECT
        customer_id,
        cur_bal,
        COALESCE(prev_bal,0)                           AS prev_bal,
        CASE 
            WHEN COALESCE(prev_bal,0) = 0
                 THEN 1.0 * cur_bal * 100              -- previous balance is zero
            ELSE (cur_bal - prev_bal) * 100.0 / prev_bal
        END                                            AS growth_rate
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id 
                ORDER BY     month_start DESC
            ) AS rn
        FROM latest_vs_prev
    )
    WHERE rn = 1
)
SELECT 
    ROUND(
        100.0 * SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END)
        / COUNT(*)
    , 4) AS pct_customers_growth_gt_5
FROM most_recent;