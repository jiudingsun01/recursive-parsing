WITH monthly_balances AS (
    /* 1.  Net month-end balance for every customer & month in 2020 */
    SELECT
        customer_id,
        CAST( strftime('%m', "txn_date") AS INTEGER )           AS month_num,
        SUM(
            CASE 
                WHEN txn_type = 'deposit'    THEN  txn_amount
                WHEN txn_type = 'withdrawal' THEN -txn_amount
                ELSE 0
            END
        )                                                       AS month_end_balance
    FROM customer_transactions
    WHERE "txn_date" BETWEEN '2020-01-01' AND '2020-12-31'
    GROUP BY customer_id,
             month_num
),
positive_counts AS (
    /* 2.  For each month: how many customers finished with a positive balance? */
    SELECT
        month_num,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END) AS positive_cust_cnt
    FROM   monthly_balances
    GROUP BY month_num
),
highest_month AS (
    /* 3a.  Month with the most customers in positive territory */
    SELECT *
    FROM   positive_counts
    ORDER BY positive_cust_cnt DESC, month_num
    LIMIT 1
),
lowest_month AS (
    /* 3b.  Month with the fewest customers in positive territory */
    SELECT *
    FROM   positive_counts
    ORDER BY positive_cust_cnt ASC, month_num
    LIMIT 1
),
avg_highest AS (
    /* 4a.  Average month-end balance in the highest-count month */
    SELECT AVG(month_end_balance) AS avg_bal_high
    FROM   monthly_balances
    WHERE  month_num = (SELECT month_num FROM highest_month)
),
avg_lowest AS (
    /* 4b.  Average month-end balance in the lowest-count month */
    SELECT AVG(month_end_balance) AS avg_bal_low
    FROM   monthly_balances
    WHERE  month_num = (SELECT month_num FROM lowest_month)
)
SELECT
    (SELECT month_num FROM highest_month)                 AS highest_positive_balance_month,
    (SELECT positive_cust_cnt FROM highest_month)         AS highest_month_positive_customer_count,
    ROUND((SELECT avg_bal_high FROM avg_highest), 4)      AS highest_month_average_balance,
    (SELECT month_num FROM lowest_month)                  AS lowest_positive_balance_month,
    (SELECT positive_cust_cnt FROM lowest_month)          AS lowest_month_positive_customer_count,
    ROUND((SELECT avg_bal_low FROM avg_lowest), 4)        AS lowest_month_average_balance,
    ROUND( (SELECT avg_bal_high FROM avg_highest)
          - (SELECT avg_bal_low  FROM avg_lowest), 4)     AS difference_between_averages;