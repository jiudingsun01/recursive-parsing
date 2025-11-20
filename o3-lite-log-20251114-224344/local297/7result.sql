WITH monthly_nets AS (
    /* 1.  Net amount (deposits – withdrawals) for the first day of each month */
    SELECT
        customer_id,
        DATE(txn_date, 'start of month')          AS month_start,
        SUM(
            CASE
                WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal'  THEN -txn_amount
                ELSE 0
            END
        )                                         AS monthly_net
    FROM customer_transactions
    GROUP BY customer_id,
             DATE(txn_date, 'start of month')
),
monthly_balances AS (
    /* 2.  Cumulative closing balance for every month */
    SELECT
        customer_id,
        month_start,
        monthly_net,
        SUM(monthly_net) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                         AS closing_balance
    FROM monthly_nets
),
balances_with_prev AS (
    /* 3.  Previous month’s closing balance + row number for latest month */
    SELECT
        customer_id,
        month_start,
        closing_balance,
        LAG(closing_balance) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
        )                                         AS prev_balance,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY month_start DESC
        )                                         AS rn
    FROM monthly_balances
),
latest_balances AS (
    /* 4.  Most-recent month per customer & growth-rate calculation */
    SELECT
        customer_id,
        closing_balance,
        COALESCE(prev_balance,0)                  AS prev_balance,
        CASE
            WHEN COALESCE(prev_balance,0)=0
                 THEN closing_balance * 100.0
            ELSE (closing_balance - prev_balance) * 100.0 / prev_balance
        END                                       AS growth_rate
    FROM balances_with_prev
    WHERE rn = 1          -- keep only the latest month for each customer
),
summary AS (
    /* 5.  Count customers above 5 % growth */
    SELECT
        COUNT(*)                                              AS total_customers,
        SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END)      AS grow_over_5
    FROM   latest_balances
)
SELECT
    ROUND(grow_over_5 * 100.0 / total_customers, 4) AS pct_customers_growth_gt_5
FROM   summary;