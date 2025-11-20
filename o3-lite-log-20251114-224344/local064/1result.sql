WITH month_nets AS (
    /* 1.  Net movement (month-end balance) per customer per month in 2020 */
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date)   AS month_2020,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit'      THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal'   THEN -txn_amount
                ELSE 0
            END
        ) AS month_end_balance
    FROM customer_transactions
    WHERE substr(txn_date,1,4) = '2020'
    GROUP BY customer_id,
             month_2020
),
month_stats AS (
    /* 2.  For every month: number of customers with a positive balance and the average balance */
    SELECT
        month_2020,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END) AS positive_customer_cnt,
        AVG(month_end_balance)                                 AS avg_month_end_balance
    FROM month_nets
    GROUP BY month_2020
),
max_month AS (
    /* 3a.  Month with the highest count of customers with positive balances */
    SELECT *
    FROM month_stats
    ORDER BY positive_customer_cnt DESC, month_2020
    LIMIT 1
),
min_month AS (
    /* 3b.  Month with the lowest count of customers with positive balances */
    SELECT *
    FROM month_stats
    ORDER BY positive_customer_cnt ASC, month_2020
    LIMIT 1
)
SELECT
    max_month.month_2020  AS highest_positive_balance_month,
    max_month.positive_customer_cnt AS highest_positive_balance_customer_cnt,
    ROUND(max_month.avg_month_end_balance,4) AS highest_month_avg_balance,
    min_month.month_2020  AS lowest_positive_balance_month,
    min_month.positive_customer_cnt AS lowest_positive_balance_customer_cnt,
    ROUND(min_month.avg_month_end_balance,4) AS lowest_month_avg_balance,
    ROUND(max_month.avg_month_end_balance - min_month.avg_month_end_balance,4) 
        AS difference_between_averages
FROM max_month
CROSS JOIN min_month;