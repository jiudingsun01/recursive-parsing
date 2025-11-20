WITH monthly_balance AS (
    /* 1. work out each customer’s net balance for every month in 2020          */
    SELECT
        customer_id,
        strftime('%m', txn_date)        AS month,      -- ‘01’ … ‘12’
        SUM(
            CASE
                WHEN txn_type = 'deposit'    THEN  txn_amount
                WHEN txn_type = 'withdrawal' THEN -txn_amount
                ELSE 0
            END
        ) AS month_end_balance
    FROM customer_transactions
    WHERE strftime('%Y', txn_date) = '2020'
    GROUP BY customer_id,
             strftime('%m', txn_date)
),
positive_counts AS (
    /* 2. how many customers finished the month with a positive balance?        */
    SELECT
        month,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END) 
            AS positive_customer_count
    FROM monthly_balance
    GROUP BY month
),
max_month AS (
    /* 3. month with the most positive-balance customers                        */
    SELECT month,
           positive_customer_count
    FROM positive_counts
    ORDER BY positive_customer_count DESC, month          -- tie-break: earliest
    LIMIT 1
),
min_month AS (
    /* 4. month with the fewest positive-balance customers                      */
    SELECT month,
           positive_customer_count
    FROM positive_counts
    ORDER BY positive_customer_count ASC, month
    LIMIT 1
),
avg_balance_max AS (
    /* 5. average month-end balance for the month found in step 3               */
    SELECT AVG(month_end_balance) AS avg_balance
    FROM monthly_balance
    WHERE month = (SELECT month FROM max_month)
),
avg_balance_min AS (
    /* 6. average month-end balance for the month found in step 4               */
    SELECT AVG(month_end_balance) AS avg_balance
    FROM monthly_balance
    WHERE month = (SELECT month FROM min_month)
)
SELECT
    (SELECT month FROM max_month)                        AS month_with_highest_positive_balances,
    (SELECT month FROM min_month)                        AS month_with_lowest_positive_balances,
    ROUND((SELECT avg_balance FROM avg_balance_max), 4) AS average_balance_highest_month,
    ROUND((SELECT avg_balance FROM avg_balance_min), 4) AS average_balance_lowest_month,
    ROUND(
        (SELECT avg_balance FROM avg_balance_max) -
        (SELECT avg_balance FROM avg_balance_min), 4
    )                                                   AS difference_between_averages;