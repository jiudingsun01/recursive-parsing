WITH monthly_net AS (
    /* 1.  Net amount (deposits – withdrawals) per customer for every month */
    SELECT
        "customer_id",
        DATE("txn_date",'start of month')            AS month_start,
        SUM(
            CASE 
                WHEN "txn_type" = 'deposit'     THEN  "txn_amount"
                WHEN "txn_type" = 'withdrawal'  THEN - "txn_amount"
                ELSE 0
            END
        )                                           AS net_amount
    FROM   "customer_transactions"
    GROUP  BY "customer_id",
              DATE("txn_date",'start of month')
),
closing_balance AS (
    /* 2.  Running (cumulative) closing balance for each customer */
    SELECT
        "customer_id",
        month_start,
        SUM(net_amount) OVER (
            PARTITION BY "customer_id"
            ORDER BY     month_start
        ) AS closing_balance
    FROM   monthly_net
),
latest_balance AS (
    /* 3.  Latest month’s closing balance and the immediately-previous balance */
    SELECT
        "customer_id",
        closing_balance                             AS curr_balance,
        LAG(closing_balance) OVER (
            PARTITION BY "customer_id"
            ORDER BY     month_start
        )                                           AS prev_balance,
        ROW_NUMBER() OVER (
            PARTITION BY "customer_id"
            ORDER BY     month_start DESC
        )                                           AS rn
    FROM closing_balance
),
customer_growth AS (
    /* 4.  Growth rate for each customer’s most-recent month */
    SELECT
        "customer_id",
        curr_balance,
        COALESCE(prev_balance,0)                    AS prev_balance,
        CASE
            WHEN COALESCE(prev_balance,0)=0
                 THEN curr_balance * 100.0
            ELSE (curr_balance - prev_balance) * 100.0 / prev_balance
        END                                         AS growth_rate
    FROM   latest_balance
    WHERE  rn = 1          -- keep only the most recent month per customer
),
summary AS (
    /* 5.  Totals needed for the final percentage */
    SELECT
        COUNT(*)                                            AS total_customers,
        SUM(CASE WHEN growth_rate > 5 THEN 1 ELSE 0 END)    AS growing_customers
    FROM customer_growth
)
SELECT
    ROUND(growing_customers * 100.0 / total_customers, 4)   AS pct_customers_growth_gt_5
FROM summary;