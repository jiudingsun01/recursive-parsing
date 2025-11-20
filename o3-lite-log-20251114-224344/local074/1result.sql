WITH RECURSIVE
/* 1. Find the overall first and last transaction months in the data */
date_bounds AS (
    SELECT
        date(MIN("txn_date"), 'start of month') AS start_month,
        date(MAX("txn_date"), 'start of month') AS end_month
    FROM "customer_transactions"
),

/* 2. Generate every month between the first and last month */
months(month_start) AS (
    SELECT start_month FROM date_bounds
    UNION ALL
    SELECT date(month_start, '+1 month')
    FROM months, date_bounds
    WHERE month_start < end_month
),

/* 3. Earliest month a customer is active (to avoid showing months before they existed) */
customer_bounds AS (
    SELECT
        "customer_id",
        date(MIN("txn_date"), 'start of month') AS first_month
    FROM "customer_transactions"
    GROUP BY "customer_id"
),

/* 4. Net movement (deposit = +ve, withdrawal = –ve) per customer-month */
monthly_txn AS (
    SELECT
        "customer_id",
        date("txn_date", 'start of month') AS month_start,
        SUM(
            CASE
                WHEN "txn_type" = 'deposit'    THEN  "txn_amount"
                WHEN "txn_type" = 'withdrawal' THEN - "txn_amount"
                ELSE 0
            END
        ) AS monthly_change
    FROM "customer_transactions"
    GROUP BY "customer_id", month_start
),

/* 5. All months for every customer from their first month onward */
customer_months AS (
    SELECT
        cb."customer_id",
        m.month_start
    FROM customer_bounds cb
    JOIN months m
      ON m.month_start >= cb.first_month
)

/* 6. Produce final balance statement */
SELECT
    cm."customer_id",
    strftime('%Y-%m', cm.month_start)        AS month_year,
    COALESCE(mt.monthly_change, 0)           AS monthly_change,
    SUM(COALESCE(mt.monthly_change, 0))
        OVER (PARTITION BY cm."customer_id"
              ORDER BY cm.month_start)       AS closing_balance
FROM customer_months cm
LEFT JOIN monthly_txn mt
       ON mt."customer_id" = cm."customer_id"
      AND mt.month_start   = cm.month_start
ORDER BY cm."customer_id", cm.month_start;