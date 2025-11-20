/*  Monthly closing balances, monthly changes and running (cumulative) balances
    for every customer – months with no activity are included with a 0 change  */

WITH month_limits AS (          -- overall first and last month in the data
    SELECT
        DATE(MIN(txn_date), 'start of month') AS min_month,
        DATE(MAX(txn_date), 'start of month') AS max_month
    FROM customer_transactions
),

/* build a complete calendar of months between min-month and max-month */
all_months(month_start) AS (
    SELECT min_month FROM month_limits
    UNION ALL
    SELECT DATE(month_start, '+1 month')
    FROM   all_months, month_limits
    WHERE  month_start < max_month
),

/* list of every customer */
customers AS (
    SELECT DISTINCT customer_id
    FROM   customer_transactions
),

/* every customer × every month in the calendar */
customer_months AS (
    SELECT c.customer_id,
           m.month_start
    FROM   customers c
    CROSS  JOIN all_months m
),

/* net change per customer per month (deposit = +, withdrawal = −) */
monthly_net AS (
    SELECT
        customer_id,
        DATE(txn_date, 'start of month')     AS month_start,
        SUM(CASE
                WHEN LOWER(txn_type) = 'deposit'    THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal' THEN -txn_amount
                ELSE 0
            END)                            AS monthly_change
    FROM   customer_transactions
    GROUP  BY customer_id, month_start
),

/* combine the full customer-month grid with actual movements
   (months without movements get a 0 change) */
combined AS (
    SELECT
        cm.customer_id,
        cm.month_start,
        COALESCE(mn.monthly_change, 0) AS monthly_change
    FROM   customer_months cm
    LEFT   JOIN monthly_net mn
           ON cm.customer_id = mn.customer_id
          AND cm.month_start = mn.month_start
),

/* running (cumulative) balance per customer */
running_balances AS (
    SELECT
        customer_id,
        month_start,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY     month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM combined
)

SELECT
    customer_id,
    strftime('%Y-%m', month_start) AS month_year,
    monthly_change,
    closing_balance          -- balance at end of the month
FROM   running_balances
ORDER  BY customer_id, month_start;