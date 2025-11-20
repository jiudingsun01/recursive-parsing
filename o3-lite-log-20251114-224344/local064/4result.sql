WITH monthly_balances AS (
    /* 1.  Calculate each customer’s month-end balance for every month in 2020                */
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date)        AS month_yyyy_mm,
        SUM(
            CASE
                WHEN txn_type = 'deposit'     THEN  txn_amount     -- deposits add
                WHEN txn_type = 'withdrawal'  THEN -txn_amount     -- withdrawals subtract
                ELSE 0                                           -- ignore any other type
            END
        )                                   AS month_end_balance
    FROM customer_transactions
    WHERE txn_date BETWEEN '2020-01-01' AND '2020-12-31'
    GROUP BY customer_id,
             month_yyyy_mm
),
month_level AS (
    /* 2.  Per month: how many customers finished with a positive balance?
           Also get the average balance across ALL customers for that month                */
    SELECT
        month_yyyy_mm,
        SUM(CASE WHEN month_end_balance > 0 THEN 1 ELSE 0 END)   AS positive_cust_cnt,
        AVG(month_end_balance)                                   AS avg_month_end_bal
    FROM monthly_balances
    GROUP BY month_yyyy_mm
),
highest_month AS (
    /* 3.  Month with the most customers in positive territory                              */
    SELECT *
    FROM month_level
    ORDER BY positive_cust_cnt DESC, month_yyyy_mm      -- tie-break by later month
    LIMIT 1
),
lowest_month AS (
    /* 4.  Month with the fewest customers in positive territory                            */
    SELECT *
    FROM month_level
    ORDER BY positive_cust_cnt ASC, month_yyyy_mm       -- tie-break by earlier month
    LIMIT 1
)
SELECT
    h.month_yyyy_mm          AS highest_positive_month,
    h.positive_cust_cnt      AS highest_positive_count,
    ROUND(h.avg_month_end_bal,4) AS avg_balance_highest_month,
    l.month_yyyy_mm          AS lowest_positive_month,
    l.positive_cust_cnt      AS lowest_positive_count,
    ROUND(l.avg_month_end_bal,4) AS avg_balance_lowest_month,
    ROUND(h.avg_month_end_bal - l.avg_month_end_bal,4)  AS difference_between_averages
FROM highest_month h
CROSS JOIN lowest_month l;