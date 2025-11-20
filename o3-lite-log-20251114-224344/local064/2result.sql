WITH per_customer_month_balance AS (
    /* 1.  Calculate each customer's month-end balance for every month in 2020              */
    SELECT
        customer_id,
        /* month_key will look like 2020-01, 2020-02 … */
        strftime('%Y-%m', txn_date)            AS month_key,
        SUM(
            CASE
                WHEN txn_type = 'deposit'    THEN  txn_amount      /* deposits add  */
                WHEN txn_type = 'withdrawal' THEN -txn_amount      /* withdrawals subtract */
                ELSE 0
            END
        )                                      AS month_end_balance
    FROM customer_transactions
    WHERE substr(txn_date,1,4) = '2020'        /* only 2020 data   */
    GROUP BY
        customer_id,
        month_key
),
monthly_stats AS (
    /* 2.  For each month, count customers with positive balances and get the average balance */
    SELECT
        month_key,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END)  AS positive_customer_count,
        AVG(month_end_balance)                                  AS avg_balance
    FROM per_customer_month_balance
    GROUP BY month_key
),
max_month AS (
    /* 3.  Month with the highest number of positive-balance customers */
    SELECT
        month_key,
        positive_customer_count,
        avg_balance
    FROM monthly_stats
    ORDER BY positive_customer_count DESC, month_key
    LIMIT 1
),
min_month AS (
    /* 4.  Month with the lowest number of positive-balance customers */
    SELECT
        month_key,
        positive_customer_count,
        avg_balance
    FROM monthly_stats
    ORDER BY positive_customer_count ASC, month_key
    LIMIT 1
)
SELECT
    m_max.month_key  AS highest_positive_balance_month,
    m_min.month_key  AS lowest_positive_balance_month,
    ROUND(m_max.avg_balance,4) AS avg_balance_high_month,
    ROUND(m_min.avg_balance,4) AS avg_balance_low_month,
    ROUND(m_max.avg_balance - m_min.avg_balance,4) AS difference_between_averages
FROM max_month m_max
CROSS JOIN min_month m_min;