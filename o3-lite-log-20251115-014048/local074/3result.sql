WITH
/* 1 ─────────────── Normalise every transaction into a signed value (+deposit / –withdrawal) */
txn AS (
    SELECT
        customer_id,
        DATE(txn_date)                             AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit'     THEN +txn_amount
            WHEN LOWER(txn_type) = 'withdrawal'  THEN -txn_amount
            ELSE 0
        END                                       AS signed_amount
    FROM customer_transactions
),

/* 2 ─────────────── Identify the first and last months that exist in the data */
date_bounds AS (
    SELECT
        DATE(SUBSTR(MIN(txn_date),1,7) || '-01')  AS first_month,
        DATE(SUBSTR(MAX(txn_date),1,7) || '-01')  AS last_month
    FROM customer_transactions
),

/* 3 ─────────────── Build a complete calendar of months between those bounds (inclusive) */
calendar(month_start) AS (
    SELECT first_month FROM date_bounds
    UNION ALL
    SELECT DATE(month_start, '+1 month')
    FROM   calendar, date_bounds
    WHERE  DATE(month_start, '+1 month') <= last_month
),

/* 4 ─────────────── Create every customer-month combination so blank months are preserved */
customer_months AS (
    SELECT
        c.customer_id,
        cal.month_start
    FROM (SELECT DISTINCT customer_id FROM customer_transactions)  AS c
    CROSS JOIN calendar                                            AS cal
),

/* 5 ─────────────── Net change for the months that actually have activity */
monthly_change AS (
    SELECT
        customer_id,
        DATE(SUBSTR(txn_date,1,7) || '-01')      AS month_start,
        SUM(signed_amount)                       AS net_change
    FROM txn
    GROUP BY customer_id, month_start
),

/* 6 ─────────────── Combine the full month grid with real changes (default to zero) */
combined AS (
    SELECT
        cm.customer_id,
        cm.month_start,
        COALESCE(mc.net_change,0)                AS monthly_change
    FROM customer_months AS cm
    LEFT JOIN monthly_change AS mc
           ON  cm.customer_id = mc.customer_id
           AND cm.month_start = mc.month_start
),

/* 7 ─────────────── Running cumulative balance (closing balance at end of each month) */
balances AS (
    SELECT
        customer_id,
        month_start,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                         AS closing_balance
    FROM combined
)

/* 8 ─────────────── Final output */
SELECT
    customer_id,
    STRFTIME('%Y-%m', month_start)  AS month,
    monthly_change,
    closing_balance
FROM balances
ORDER BY customer_id, month_start;