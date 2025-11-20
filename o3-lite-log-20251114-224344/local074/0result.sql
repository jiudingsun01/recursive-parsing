/* -----------------------------------------------------------
   Monthly closing balances for every customer
   -----------------------------------------------------------
   1. Create a month calendar that runs from the earliest
      transaction month to the latest transaction month.

   2. Cross-join that calendar to the list of all customers so
      every customer has a row for every month (even when no
      activity occurred).

   3. Work out the net change for each customer in every month
      (+ for deposits, – for any other txn_type).

   4. Merge the calendar with the monthly changes, filling
      missing months with 0 change.

   5. Use a window function to accumulate the changes in
      chronological order, giving the month-end (closing)
      balance.

   The result shows, for every customer and every month:
        • the month (YYYY-MM)
        • the net change during that month
        • the closing balance at the end of that month
----------------------------------------------------------- */
WITH
-- 1. overall date range
date_bounds AS (
    SELECT
        date(min(txn_date), 'start of month') AS start_month,
        date(max(txn_date), 'start of month') AS end_month
    FROM customer_transactions
),

-- 1.5 month calendar (recursive CTE)
months(month_start) AS (
    SELECT start_month FROM date_bounds
    UNION ALL
    SELECT date(month_start, '+1 month')
    FROM months, date_bounds
    WHERE month_start < end_month
),

-- 2. list of customers
customers AS (
    SELECT DISTINCT customer_id FROM customer_transactions
),

-- 2. calendar for every customer–month combination
customer_months AS (
    SELECT
        c.customer_id,
        m.month_start
    FROM customers c
    CROSS JOIN months m
),

-- 3. net change per customer per month
monthly_changes AS (
    SELECT
        customer_id,
        date(txn_date, 'start of month') AS month_start,
        SUM(
            CASE
                WHEN txn_type = 'deposit' THEN txn_amount          -- deposits add
                ELSE -txn_amount                                   -- any other type subtracts
            END
        ) AS monthly_net_change
    FROM customer_transactions
    GROUP BY customer_id, date(txn_date, 'start of month')
),

-- 4. merge calendar & changes; missing months => 0 change
customer_month_balances AS (
    SELECT
        cm.customer_id,
        cm.month_start,
        COALESCE(mc.monthly_net_change, 0) AS monthly_net_change
    FROM customer_months  cm
    LEFT JOIN monthly_changes mc
           ON  cm.customer_id = mc.customer_id
           AND cm.month_start = mc.month_start
),

-- 5. running (cumulative) balance
running_balances AS (
    SELECT
        customer_id,
        month_start,
        monthly_net_change,
        SUM(monthly_net_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM customer_month_balances
)

-- final output
SELECT
    customer_id,
    strftime('%Y-%m', month_start)  AS month_year,
    monthly_net_change              AS monthly_change,
    closing_balance                 AS month_end_balance
FROM running_balances
ORDER BY customer_id, month_start;