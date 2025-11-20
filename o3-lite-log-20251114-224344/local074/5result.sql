WITH customers AS (          -- every customer that has ever transacted
    SELECT DISTINCT customer_id
    FROM customer_transactions
),

months AS (                  -- every calendar month covered by the data
    SELECT DISTINCT
           strftime('%Y-%m', txn_date) AS month_year
    FROM customer_transactions
),

customer_months AS (         -- Cartesian product so every customer has every month
    SELECT c.customer_id,
           m.month_year
    FROM customers c
    CROSS JOIN months  m
),

monthly_change AS (          -- net change (deposit = + , anything else = – ) per month
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date)           AS month_year,
        SUM(
            CASE
                WHEN txn_type = 'deposit'  THEN  txn_amount   -- money in
                ELSE                       -1 * txn_amount    -- money out
            END
        )                                     AS monthly_change
    FROM customer_transactions
    GROUP BY customer_id,
             strftime('%Y-%m', txn_date)
),

monthly_balances AS (        -- attach the net change to every customer-month
    SELECT
        cm.customer_id,
        cm.month_year,
        COALESCE(mc.monthly_change, 0) AS monthly_change      -- 0 if no activity
    FROM customer_months cm
    LEFT JOIN monthly_change mc
           ON  mc.customer_id = cm.customer_id
           AND mc.month_year   = cm.month_year
)

SELECT
    customer_id,
    month_year,
    monthly_change,
    -- running total gives the closing balance at the end of the month
    SUM(monthly_change)
        OVER (PARTITION BY customer_id
              ORDER BY month_year
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)  AS cumulative_balance
FROM   monthly_balances
ORDER BY
    customer_id,
    month_year;