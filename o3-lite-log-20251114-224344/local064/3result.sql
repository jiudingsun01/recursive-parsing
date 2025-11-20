WITH month_balances AS (
    /* 1.  Net balance for every customer for each month of 2020               */
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date)      AS month_yr,
        SUM(
            CASE
                WHEN LOWER(txn_type) = 'deposit'     THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal'  THEN -txn_amount
                ELSE 0
            END
        )                                AS month_end_balance
    FROM customer_transactions
    WHERE strftime('%Y', txn_date) = '2020'
    GROUP BY customer_id, month_yr
),
month_summary AS (
    /* 2.  Per-month summary: count of customers with positive balance
           and the average balance across ALL customers who had a balance     */
    SELECT
        month_yr,
        COUNT( CASE WHEN month_end_balance > 0 THEN 1 END )   AS positive_cust_cnt,
        AVG(month_end_balance)                                AS avg_month_end_balance
    FROM month_balances
    GROUP BY month_yr
),
extremes AS (
    /* 3.  Identify the months with highest and lowest positive-customer count */
    SELECT
        -- month with the greatest number of customers in positive balance
        (SELECT month_yr
         FROM   month_summary
         ORDER  BY positive_cust_cnt DESC, month_yr               /* tie-break earliest */
         LIMIT 1)                         AS max_pos_month,

        (SELECT positive_cust_cnt
         FROM   month_summary
         ORDER  BY positive_cust_cnt DESC, month_yr
         LIMIT 1)                         AS max_pos_cnt,

        (SELECT avg_month_end_balance
         FROM   month_summary
         ORDER  BY positive_cust_cnt DESC, month_yr
         LIMIT 1)                         AS max_pos_avg_balance,

        -- month with the fewest customers in positive balance
        (SELECT month_yr
         FROM   month_summary
         ORDER  BY positive_cust_cnt ASC, month_yr               /* tie-break earliest */
         LIMIT 1)                         AS min_pos_month,

        (SELECT positive_cust_cnt
         FROM   month_summary
         ORDER  BY positive_cust_cnt ASC, month_yr
         LIMIT 1)                         AS min_pos_cnt,

        (SELECT avg_month_end_balance
         FROM   month_summary
         ORDER  BY positive_cust_cnt ASC, month_yr
         LIMIT 1)                         AS min_pos_avg_balance
),
results AS (
    /* 4.  Final result with the requested difference in average balances      */
    SELECT
        max_pos_month          AS month_with_most_positive_balances,
        max_pos_cnt            AS positive_customer_count_in_that_month,
        ROUND(max_pos_avg_balance, 4) AS avg_balance_that_month,

        min_pos_month          AS month_with_least_positive_balances,
        min_pos_cnt            AS positive_customer_count_in_that_month,
        ROUND(min_pos_avg_balance, 4) AS avg_balance_that_month,

        ROUND( max_pos_avg_balance - min_pos_avg_balance , 4 )
                                AS difference_between_averages
    FROM extremes
)
SELECT * FROM results;