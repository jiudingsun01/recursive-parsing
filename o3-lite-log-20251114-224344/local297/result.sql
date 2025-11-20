WITH monthly_net AS (         -- 1. monthly net deposits (+) / withdrawals (-)
    SELECT
        customer_id,
        DATE(strftime('%Y-%m-01', txn_date)) AS month_start,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal'  THEN -txn_amount
                ELSE 0
            END
        ) AS net_amount
    FROM customer_transactions
    GROUP BY
        customer_id,
        DATE(strftime('%Y-%m-01', txn_date))
),

closing_balances AS (         -- 2. cumulative closing balance per month
    SELECT
        customer_id,
        month_start,
        SUM(net_amount) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM monthly_net
),

latest_growth AS (            -- 3. most-recent month & growth rate components
    SELECT
        customer_id,
        month_start                                 AS recent_month,
        closing_balance                             AS recent_closing,
        COALESCE(
            LAG(closing_balance) OVER (
                PARTITION BY customer_id
                ORDER BY month_start
            ), 0
        )                                           AS prev_closing
    FROM closing_balances
),

latest_per_customer AS (      -- 4. keep only the latest month per customer
    SELECT *
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY customer_id
                ORDER BY recent_month DESC
            ) AS rn
        FROM latest_growth
    )
    WHERE rn = 1
),

growth_flag AS (              -- 5. compute growth rate & flag >5%
    SELECT
        customer_id,
        CASE
            WHEN prev_closing = 0
                 THEN recent_closing * 100.0
            ELSE (recent_closing - prev_closing) * 100.0 / prev_closing
        END AS growth_rate
    FROM latest_per_customer
)

-- 6. final percentage of customers with growth rate > 5%
SELECT
    ROUND(
        100.0 * SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END) / COUNT(*)
    , 4) AS pct_customers_growth_gt_5
FROM growth_flag;