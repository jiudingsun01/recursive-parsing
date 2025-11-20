/*==============================================================
  Monthly closing balances for every customer
  -------------------------------------------------------------
  1. Convert each transaction into a signed amount
     (+ for deposits, – for withdrawals/other).
  2. Aggregate to one “monthly change” per customer & month.
  3. Work out each customer’s first and last month with activity.
  4. Build a full, gap-free month series (recursive CTE) for every
     customer between their min & max months.
  5. Join the month series to the actual monthly changes, filling
     missing months with 0.
  6. Calculate the running (cumulative) balance using a window
     function so that every month has a closing balance even when
     no activity occurred in that month.
==============================================================*/
WITH
-- 1.  Sign every transaction
txn AS (
    SELECT
        customer_id,
        /* normalise each date to the first day of its month */
        date(substr(txn_date,1,7) || '-01')           AS month_start,
        CASE
            WHEN lower(txn_type) = 'deposit'                        THEN  txn_amount
            WHEN lower(txn_type) IN ('withdrawal','withdraw')       THEN -txn_amount
            /* fallback for any other type (treat as withdrawal)  */
            ELSE -txn_amount
        END                                                         AS signed_amount
    FROM customer_transactions
),

-- 2.  Net change per month
monthly_change AS (
    SELECT
        customer_id,
        strftime('%Y-%m', month_start)   AS month_ym,   -- e.g. 2020-01
        SUM(signed_amount)               AS monthly_change
    FROM txn
    GROUP BY customer_id, month_start
),

-- 3.  First & last active month
bounds AS (
    SELECT
        customer_id,
        MIN(month_ym) AS min_month,
        MAX(month_ym) AS max_month
    FROM monthly_change
    GROUP BY customer_id
),

-- 4.  Recursive month series for every customer
months AS (
    /* anchor row = first active month */
    SELECT
        customer_id,
        min_month AS month_ym
    FROM bounds
    
    UNION ALL
    
    /* recurse forward one month at a time until last month */
    SELECT
        m.customer_id,
        strftime('%Y-%m', date(m.month_ym || '-01', '+1 month')) AS month_ym
    FROM months  m
    JOIN bounds  b
          ON  m.customer_id = b.customer_id
    WHERE m.month_ym < b.max_month
),

-- 5.  Combine full month list with actual changes
all_months AS (
    SELECT
        m.customer_id,
        m.month_ym,
        COALESCE(mc.monthly_change, 0)  AS monthly_change
    FROM months              m
    LEFT JOIN monthly_change mc
           ON  m.customer_id = mc.customer_id
           AND m.month_ym    = mc.month_ym
),

-- 6.  Calculate cumulative closing balance
balances AS (
    SELECT
        customer_id,
        month_ym,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_ym
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM all_months
)

-- Final ordered output
SELECT
    customer_id,
    month_ym       AS month,
    monthly_change,
    closing_balance
FROM balances
ORDER BY customer_id, month;