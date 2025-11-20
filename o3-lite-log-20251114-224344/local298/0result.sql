/* -------------------------------------------------------------
   Monthly total customer balance on the 1st of every month
   (which represents the closing balance of the previous month).
   • Deposits increase a customer’s balance, any other txn_type
     is treated as a withdrawal (negative amount).
   • Any customer balance that is negative is reset to 0 before
     summing.
   • The very first month in the data set is used only to
     establish the opening balances and is not returned.
--------------------------------------------------------------*/

WITH txns AS (   -- 1.  normalise sign of each transaction
    SELECT
        customer_id,
        DATE(txn_date)                            AS txn_date,
        CASE 
            WHEN LOWER(txn_type) = 'deposit' 
                 THEN txn_amount                  -- positive
            ELSE -txn_amount                      -- negative for purchase/withdrawal
        END                                       AS amt
    FROM customer_transactions
),
month_txn AS (   -- 2. aggregate to month level (month starts)
    SELECT
        customer_id,
        DATE(STRFTIME('%Y-%m-01', txn_date))      AS month_start,
        SUM(amt)                                  AS month_net
    FROM txns
    GROUP BY customer_id,
             month_start
),
running_bal AS ( -- 3. cumulative balance per customer
    SELECT
        customer_id,
        month_start,
        SUM(month_net) OVER (
            PARTITION BY customer_id 
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                         AS balance_eom
    FROM month_txn
),
shift_to_first AS (  -- 4. balance *as of* 1st of following month
    SELECT
        DATE(month_start, '+1 month')             AS month_on_first,
        CASE 
            WHEN balance_eom < 0 THEN 0 
            ELSE balance_eom 
        END                                       AS adj_balance
    FROM running_bal
),
total_prev_bal AS (   -- 5. total previous-month balance over all customers
    SELECT
        month_on_first                            AS month,
        SUM(adj_balance)                          AS total_balance
    FROM shift_to_first
    GROUP BY month_on_first
),
-- 6. identify first month (to exclude from output)
first_data_month AS (
    SELECT DATE(STRFTIME('%Y-%m-01', MIN(txn_date)), '+1 month') AS first_valid_month
    FROM customer_transactions
)

SELECT
    month          AS month,
    total_balance  AS total_prev_month_balance
FROM total_prev_bal
WHERE month >= (SELECT first_valid_month FROM first_data_month) -- exclude baseline month
ORDER BY month;