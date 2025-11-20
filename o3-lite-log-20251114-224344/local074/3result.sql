WITH RECURSIVE
/* 1. Place the correct sign on each transaction */
txn_signed AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit'    THEN  txn_amount
            WHEN LOWER(txn_type) = 'withdrawal' THEN -txn_amount
            ELSE 0
        END          AS amount
    FROM customer_transactions
),

/* 2. Net change for every customer-month */
monthly_change AS (
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month_yr,
        SUM(amount)                AS net_change
    FROM txn_signed
    GROUP BY customer_id, month_yr
),

/* 3. Determine the first and last active months for each customer */
cust_span AS (
    SELECT
        customer_id,
        MIN(month_yr) AS first_month,
        MAX(month_yr) AS last_month
    FROM monthly_change
    GROUP BY customer_id
),

/* 4. Recursively build a complete month list (fills gaps) */
month_seq AS (
    -- anchor
    SELECT
        customer_id,
        first_month AS month_yr,
        last_month
    FROM cust_span
    UNION ALL
    -- recurse: add one month until the last month
    SELECT
        customer_id,
        strftime(
            '%Y-%m',
            DATE(substr(month_yr,1,4) || '-' || substr(month_yr,6,2) || '-01', '+1 month')
        )            AS month_yr,
        last_month
    FROM month_seq
    WHERE month_yr < last_month
),

/* 5. Combine full month sequence with real transactions (0 when missing) */
full_months AS (
    SELECT
        m.customer_id,
        m.month_yr,
        COALESCE(c.net_change, 0) AS net_change
    FROM month_seq m
    LEFT JOIN monthly_change c
           ON  c.customer_id = m.customer_id
           AND c.month_yr    = m.month_yr
)

/* 6. Final result: monthly change and running (closing) balance */
SELECT
    customer_id,
    month_yr          AS month_year,
    net_change        AS monthly_change,
    SUM(net_change) OVER (
        PARTITION BY customer_id
        ORDER BY month_yr
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                 AS closing_balance
FROM full_months
ORDER BY customer_id, month_yr;