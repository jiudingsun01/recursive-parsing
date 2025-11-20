WITH date_bounds AS (
    SELECT 
        DATE(MIN("txn_date")) AS min_date,
        DATE(MAX("txn_date")) AS max_date
    FROM "customer_transactions"
),

/* 1. Generate every calendar month that exists between the min and max
      transaction dates found in the data set */
generated_months(month_start) AS (
    SELECT DATE(min_date,'start of month') 
    FROM   date_bounds
    UNION ALL
    SELECT DATE(month_start,'+1 month')
    FROM   generated_months, date_bounds
    WHERE  month_start < DATE(max_date,'start of month')
),

/* 2. Create handy year-month text and keep the first day of each month */
month_list AS (
    SELECT 
        month_start,
        STRFTIME('%Y-%m',month_start) AS month_year
    FROM generated_months
),

/* 3. List of distinct customers */
customers AS (
    SELECT DISTINCT "customer_id"
    FROM "customer_transactions"
),

/* 4. Cartesian product → every customer × every month
      guarantees months with no activity are still present */
customer_months AS (
    SELECT 
        c."customer_id",
        m.month_start,
        m.month_year
    FROM customers  AS c
    CROSS JOIN month_list AS m
),

/* 5. Net change (deposits – withdrawals) for customer & month */
activity AS (
    SELECT
        "customer_id",
        STRFTIME('%Y-%m',"txn_date")      AS month_year,
        SUM(
            CASE 
                WHEN "txn_type"='deposit'      THEN  "txn_amount"
                WHEN "txn_type"='withdrawal'   THEN - "txn_amount"
                ELSE 0
            END
        ) AS monthly_change
    FROM "customer_transactions"
    GROUP BY "customer_id", STRFTIME('%Y-%m',"txn_date")
),

/* 6. Combine the full customer-month grid with actual activity */
combined AS (
    SELECT
        cm."customer_id",
        cm.month_start,
        cm.month_year,
        COALESCE(a.monthly_change,0) AS monthly_change
    FROM customer_months AS cm
    LEFT JOIN activity AS a
      ON  cm."customer_id" = a."customer_id"
      AND cm.month_year    = a.month_year
),

/* 7. Running (cumulative) balance per customer ordered by month */
running_balances AS (
    SELECT
        "customer_id",
        month_start,
        month_year,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY "customer_id"
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM combined
)

/* 8. Final output – month-end date, monthly change, closing balance */
SELECT
    "customer_id",
    DATE(month_start,'+1 month','-1 day') AS month_end,   -- closing day of month
    monthly_change,
    closing_balance
FROM running_balances
ORDER BY "customer_id", month_start;