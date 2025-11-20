WITH month_list AS (   -- 1. all year-month values that exist in the data
    SELECT DISTINCT
           strftime('%Y-%m', "txn_date") AS month_year
    FROM   "customer_transactions"
),

customer_list AS (     -- 2. every customer that appears in the data
    SELECT DISTINCT
           "customer_id"
    FROM   "customer_transactions"
),

customer_months AS (   -- 3. Cartesian product so every customer has every month
    SELECT
        c.customer_id,
        m.month_year
    FROM   customer_list c
    CROSS  JOIN month_list m
),

monthly_movements AS ( -- 4. net change (deposit = +, withdrawal = –) per customer & month
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month_year,
        SUM(
            CASE
                WHEN lower(txn_type) = 'deposit'    THEN  txn_amount
                WHEN lower(txn_type) = 'withdrawal' THEN -txn_amount
                ELSE 0
            END
        ) AS monthly_change
    FROM   customer_transactions
    GROUP  BY customer_id,
             month_year
),

base AS (              -- 5. combine grid with actual movement, fill gaps with 0
    SELECT
        cm.customer_id,
        cm.month_year,
        COALESCE(mm.monthly_change, 0) AS monthly_change
    FROM   customer_months  cm
    LEFT   JOIN monthly_movements mm
           ON  cm.customer_id = mm.customer_id
           AND cm.month_year  = mm.month_year
)

-- 6. final result with running (cumulative) balance per customer
SELECT
    customer_id,
    month_year,
    monthly_change,
    SUM(monthly_change) OVER (
        PARTITION BY customer_id
        ORDER BY month_year
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS closing_balance
FROM   base
ORDER  BY customer_id,
          month_year;