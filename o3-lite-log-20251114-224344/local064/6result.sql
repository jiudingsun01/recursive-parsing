WITH customer_month_balances AS (
    /* 1.  Net month-end balance (deposit – withdrawal) for every customer in every month of 2020 */
    SELECT
        customer_id,
        CAST(SUBSTR(txn_date, 6, 2) AS INTEGER)    AS month_num,
        SUM(
            CASE
                WHEN txn_type = 'deposit' THEN txn_amount         -- add deposits
                ELSE -txn_amount                                  -- subtract withdrawals
            END
        ) AS month_end_balance
    FROM customer_transactions
    WHERE SUBSTR(txn_date, 1, 4) = '2020'                         -- only 2020 data
    GROUP BY customer_id, month_num
),
month_stats AS (
    /* 2.  For each month:  count of customers with a positive balance and the average balance of all customers */
    SELECT
        month_num,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END)  AS positive_customer_count,
        AVG(month_end_balance)                                  AS avg_month_end_balance
    FROM customer_month_balances
    GROUP BY month_num
),
max_stats AS (
    /* 3.  Month with the highest number of customers whose balance > 0  */
    SELECT
        month_num                              AS month_highest_positive,
        positive_customer_count                AS highest_positive_count,
        avg_month_end_balance                  AS highest_month_avg_balance
    FROM month_stats
    ORDER BY positive_customer_count DESC,     -- most positives
             month_num ASC                     -- tie-breaker: earliest month
    LIMIT 1
),
min_stats AS (
    /* 4.  Month with the lowest number of customers whose balance > 0 */
    SELECT
        month_num                              AS month_lowest_positive,
        positive_customer_count                AS lowest_positive_count,
        avg_month_end_balance                  AS lowest_month_avg_balance
    FROM month_stats
    ORDER BY positive_customer_count ASC,      -- fewest positives
             month_num ASC                     -- tie-breaker: earliest month
    LIMIT 1
)
/* 5.  Final result:  both months, their average balances and the difference */
SELECT
    m.month_highest_positive                 AS month_with_highest_positive_balances,
    m.highest_positive_count                 AS highest_positive_balance_customer_count,
    m.highest_month_avg_balance              AS avg_balance_high_month,
    n.month_lowest_positive                  AS month_with_lowest_positive_balances,
    n.lowest_positive_count                  AS lowest_positive_balance_customer_count,
    n.lowest_month_avg_balance               AS avg_balance_low_month,
    (m.highest_month_avg_balance - n.lowest_month_avg_balance)
                                             AS difference_between_averages
FROM max_stats m
CROSS JOIN min_stats n;