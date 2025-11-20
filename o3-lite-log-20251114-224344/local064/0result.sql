WITH monthly_balances AS (
    /* 1.  Month-end balance for every customer and every month in 2020 */
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month,
        SUM(CASE WHEN txn_type = 'deposit'    THEN txn_amount ELSE 0 END) -
        SUM(CASE WHEN txn_type = 'withdrawal' THEN txn_amount ELSE 0 END) AS month_end_balance
    FROM customer_transactions
    WHERE txn_date >= '2020-01-01'
      AND txn_date <  '2021-01-01'
    GROUP BY customer_id, strftime('%Y-%m', txn_date)
),
positive_counts AS (
    /* 2.  For each month, how many customers finished with a positive balance? */
    SELECT
        month,
        COUNT(CASE WHEN month_end_balance > 0 THEN 1 END) AS positive_customer_count
    FROM monthly_balances
    GROUP BY month
),
month_rank AS (
    /* 3.  Calculate average balances and rank months by # positive customers */
    SELECT
        pc.month,
        pc.positive_customer_count,
        AVG(mb.month_end_balance) AS avg_balance,
        RANK() OVER (ORDER BY pc.positive_customer_count DESC) AS highest_rank,
        RANK() OVER (ORDER BY pc.positive_customer_count ASC)  AS lowest_rank
    FROM positive_counts pc
    JOIN monthly_balances mb
      ON pc.month = mb.month
    GROUP BY pc.month
),
highest AS (
    /* 4.  Month with most customers having positive balances */
    SELECT 
        month  AS highest_month,
        AVG(avg_balance) AS highest_month_avg_balance
    FROM month_rank
    WHERE highest_rank = 1
),
lowest AS (
    /* 5.  Month with fewest customers having positive balances */
    SELECT 
        month  AS lowest_month,
        AVG(avg_balance) AS lowest_month_avg_balance
    FROM month_rank
    WHERE lowest_rank = 1
)
SELECT
    h.highest_month,
    ROUND(h.highest_month_avg_balance, 4) AS highest_month_avg_balance,
    l.lowest_month,
    ROUND(l.lowest_month_avg_balance, 4)  AS lowest_month_avg_balance,
    ROUND(h.highest_month_avg_balance - l.lowest_month_avg_balance, 4) 
        AS difference_between_averages
FROM highest h
CROSS JOIN lowest l;