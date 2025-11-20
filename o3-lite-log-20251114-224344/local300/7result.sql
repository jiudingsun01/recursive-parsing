WITH RECURSIVE
/* 1. Net change (deposit – withdrawal) per customer and day */
customer_daily_change AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        SUM(CASE
                WHEN LOWER(txn_type) = 'deposit'    THEN  txn_amount
                WHEN LOWER(txn_type) = 'withdrawal' THEN -txn_amount
                ELSE 0
            END)      AS net_change
    FROM customer_transactions
    GROUP BY customer_id,
             DATE(txn_date)
),

/* 2. Earliest and latest transaction dates per customer */
customer_date_range AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS min_date,
        MAX(DATE(txn_date)) AS max_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3. Build every day for every customer and rolling balance */
balances AS (
    /* anchor: first (earliest) day */
    SELECT
        cdr.customer_id,
        cdr.min_date                       AS balance_date,
        CASE
            WHEN COALESCE(cdc.net_change,0) < 0
                 THEN 0
            ELSE COALESCE(cdc.net_change,0)
        END                                AS balance_amount,
        cdr.max_date                       AS last_date
    FROM customer_date_range        AS cdr
    LEFT JOIN customer_daily_change AS cdc
           ON cdc.customer_id = cdr.customer_id
          AND cdc.txn_date    = cdr.min_date

    UNION ALL

    /* recursive: move forward 1 day */
    SELECT
        b.customer_id,
        DATE(b.balance_date,'+1 day')      AS balance_date,
        CASE
            WHEN b.balance_amount + COALESCE(cdc.net_change,0) < 0
                 THEN 0
            ELSE b.balance_amount + COALESCE(cdc.net_change,0)
        END                                AS balance_amount,
        b.last_date
    FROM balances                 AS b
    LEFT JOIN customer_daily_change AS cdc
           ON cdc.customer_id = b.customer_id
          AND cdc.txn_date    = DATE(b.balance_date,'+1 day')
    WHERE b.balance_date < b.last_date
),

/* 4. Highest daily balance per customer per month */
monthly_customer_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', balance_date) AS month_year,
        MAX(balance_amount)             AS max_daily_balance
    FROM balances
    GROUP BY customer_id,
             month_year
)

/* 5. Sum of those maxima across all customers per month */
SELECT
    month_year,
    SUM(max_daily_balance) AS monthly_total_max_balance
FROM monthly_customer_max
GROUP BY month_year
ORDER BY month_year;