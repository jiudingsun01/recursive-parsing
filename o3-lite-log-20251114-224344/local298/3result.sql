WITH
-- 1. list of all distinct months found in the data (1st of each month)
months AS (
    SELECT DISTINCT 
           date(strftime('%Y-%m-01', "txn_date")) AS month_start
    FROM   "customer_transactions"
),
-- 2. list of every customer that ever made a transaction
customers AS (
    SELECT DISTINCT "customer_id"
    FROM   "customer_transactions"
),
-- 3. build a calendar so every customer is paired with every month
calendar AS (
    SELECT c.customer_id ,
           m.month_start
    FROM   customers c
    CROSS  JOIN months   m
),
-- 4. give each transaction its signed amount
tx AS (
    SELECT
        "customer_id",
        date("txn_date")                                  AS txn_date,
        CASE 
            WHEN lower("txn_type") = 'deposit' THEN  txn_amount
            ELSE                       -1 * txn_amount    -- treat non-deposits as outflow
        END                                               AS amount
    FROM   "customer_transactions"
),
-- 5. net movement per customer per month
monthly_net AS (
    SELECT
        customer_id,
        date(strftime('%Y-%m-01', txn_date)) AS month_start,
        SUM(amount)                          AS net_amount
    FROM   tx
    GROUP  BY customer_id, month_start
),
-- 6. attach zero where a customer had no movement in a month
calendar_net AS (
    SELECT  cal.customer_id,
            cal.month_start,
            COALESCE(mn.net_amount,0) AS net_amount
    FROM    calendar      cal
    LEFT JOIN monthly_net mn
           ON  cal.customer_id = mn.customer_id
           AND cal.month_start = mn.month_start
),
-- 7. running balance for every customer *before* the current month (i.e. as at 1st of month)
cust_balances AS (
    SELECT
        customer_id,
        month_start,
        /* cumulative sum up to previous month */
        SUM(net_amount) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS prev_balance
    FROM   calendar_net
),
-- 8. total balance across all customers per month,
--    converting any negative individual balance to zero
total_by_month AS (
    SELECT
        month_start,
        SUM( CASE
                 WHEN COALESCE(prev_balance,0) < 0 THEN 0
                 ELSE COALESCE(prev_balance,0)
             END ) AS total_balance
    FROM   cust_balances
    GROUP  BY month_start
),
-- 9. identify the very first month – used only as baseline
first_m AS (
    SELECT MIN(month_start) AS first_month
    FROM   months
)
-- 10. final result: exclude the first month and present in chronological order
SELECT
    month_start AS month,
    ROUND(total_balance,4) AS total_balance
FROM   total_by_month
WHERE  month_start <> (SELECT first_month FROM first_m)
ORDER  BY month_start;