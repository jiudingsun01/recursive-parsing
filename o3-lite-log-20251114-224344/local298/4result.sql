WITH txns AS (             -- 1. prepare signed transaction amounts
    SELECT
        customer_id,
        date(txn_date)                                              AS txn_date,
        CASE
            WHEN lower(txn_type) = 'deposit'    THEN  txn_amount    -- deposits add to balance
            WHEN lower(txn_type) = 'withdrawal' THEN -txn_amount    -- withdrawals reduce balance
            ELSE 0
        END                                                         AS amount
    FROM customer_transactions
),

months AS (                 -- 2. list every month appearing in the data (as 1st of month)
    SELECT DISTINCT
           strftime('%Y-%m-01', txn_date) AS month_start
    FROM   txns
),

customers AS (               -- 3. list of all customers
    SELECT DISTINCT customer_id FROM txns
),

customer_month_bal AS (      -- 4. balance per customer as at start (1st) of each month = sum of all earlier txns
    SELECT
        m.month_start,
        c.customer_id,
        COALESCE(SUM(t.amount),0) AS balance
    FROM   months     AS m
    CROSS JOIN customers  AS c
    LEFT  JOIN txns   AS t
           ON  t.customer_id = c.customer_id
           AND date(t.txn_date) < date(m.month_start)   -- only transactions prior to this month
    GROUP  BY m.month_start, c.customer_id
),

total_prev_bal AS (          -- 5. total previous-month balance across all users (negatives replaced with 0)
    SELECT
        month_start,
        SUM(CASE WHEN balance < 0 THEN 0 ELSE balance END) AS total_balance
    FROM   customer_month_bal
    GROUP  BY month_start
),

first_mth AS (               -- 6. identify the very first month (only for baseline)
    SELECT MIN(month_start) AS min_month
    FROM   total_prev_bal
)

-- 7. final result: every month after the first, ordered chronologically
SELECT
    month_start AS month,
    total_balance
FROM   total_prev_bal
WHERE  month_start > (SELECT min_month FROM first_mth)   -- exclude the first (baseline) month
ORDER BY month_start;