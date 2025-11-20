WITH RECURSIVE
/* 1. Build a continuous month list covering the whole data range */
month_list(month_start) AS (
    SELECT DATE((SELECT MIN(txn_date) FROM customer_transactions), 'start of month')
    UNION ALL
    SELECT DATE(month_start, '+1 month')
    FROM   month_list
    WHERE  month_start < DATE((SELECT MAX(txn_date) FROM customer_transactions), 'start of month')
),

/* 2. Standardise transaction amounts (+ for deposits, – for withdrawals) */
txn_clean AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN LOWER(txn_type) IN ('deposit','credit')                       THEN  txn_amount
            WHEN LOWER(txn_type) IN ('withdraw','withdrawal','debit')          THEN -txn_amount
            ELSE 0
        END AS change_amt
    FROM customer_transactions
),

/* 3. Create every customer-month combination (even when no activity) */
customer_months AS (
    SELECT DISTINCT
        c.customer_id,
        m.month_start
    FROM (SELECT DISTINCT customer_id FROM customer_transactions) c
    CROSS JOIN month_list m
),

/* 4. Aggregate the net change per customer per month */
monthly_change AS (
    SELECT
        customer_id,
        DATE(txn_date, 'start of month') AS month_start,
        SUM(change_amt)                  AS month_change
    FROM txn_clean
    GROUP BY customer_id, month_start
),

/* 5. Combine full grid with actual changes, filling gaps with 0 */
combined AS (
    SELECT
        cm.customer_id,
        cm.month_start,
        COALESCE(mc.month_change, 0) AS month_change
    FROM customer_months  cm
    LEFT JOIN monthly_change mc
           ON cm.customer_id = mc.customer_id
          AND cm.month_start = mc.month_start
),

/* 6. Compute running (cumulative) balance for each customer */
with_balance AS (
    SELECT
        customer_id,
        month_start,
        month_change,
        SUM(month_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
        ) AS closing_balance
    FROM combined
)

/* 7. Final result */
SELECT
    customer_id,
    STRFTIME('%Y-%m', month_start) AS month,
    month_change                   AS monthly_change,
    closing_balance                AS month_end_balance
FROM with_balance
ORDER BY customer_id, month_start;