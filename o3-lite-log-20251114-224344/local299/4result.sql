WITH
/* 1.  find each customer’s first and last transaction date */
cust_span AS (
    SELECT
        "customer_id",
        DATE(MIN("txn_date")) AS start_date,
        DATE(MAX("txn_date")) AS end_date
    FROM "customer_transactions"
    GROUP BY "customer_id"
),
/* 2.  build a complete calendar (one row per customer-day) */
all_dates AS (
    SELECT
        customer_id,
        start_date AS d,
        end_date
    FROM cust_span
    UNION ALL
    SELECT
        customer_id,
        DATE(d,'+1 day'),
        end_date
    FROM all_dates
    WHERE d < end_date
),
/* 3.  daily net movement (deposit = +, anything else = –) */
daily_net AS (
    SELECT
        "customer_id",
        DATE("txn_date") AS d,
        SUM(
            CASE WHEN "txn_type" = 'deposit'
                 THEN  "txn_amount"
                 ELSE - "txn_amount"
            END
        ) AS net_change
    FROM "customer_transactions"
    GROUP BY "customer_id", DATE("txn_date")
),
/* 4.  join calendar to movements (0 on no-txn days) */
daily_bal AS (
    SELECT
        a.customer_id,
        a.d,
        COALESCE(n.net_change,0) AS net_change
    FROM all_dates a
    LEFT JOIN daily_net n
           ON n.customer_id = a.customer_id
          AND n.d           = a.d
),
/* 5.  running (cumulative) balance */
running_bal AS (
    SELECT
        customer_id,
        d,
        SUM(net_change) OVER (
            PARTITION BY customer_id
            ORDER BY d
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS balance
    FROM daily_bal
),
/* 6.  30-day rolling average balance (needs ≥30 rows)         */
/*     negative averages coerced to 0                          */
rolling_30 AS (
    SELECT
        customer_id,
        d,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY d)          AS rn,
        AVG(balance) OVER (
            PARTITION BY customer_id
            ORDER BY d
            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
        ) AS raw_avg_30
    FROM running_bal
),
clean_30 AS (
    SELECT
        customer_id,
        d,
        CASE
            WHEN rn >= 30 THEN
                 CASE WHEN raw_avg_30 < 0 THEN 0 ELSE raw_avg_30 END
        END AS avg_30
    FROM rolling_30
    WHERE rn >= 30          /* ensures we already have 30 days */
),
/* 7.  maximum 30-day average per customer-month               */
monthly_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', d) AS month,
        MAX(avg_30)          AS max_avg_30
    FROM clean_30
    GROUP BY customer_id, month
),
/* 8.  discard each customer’s first (baseline) month          */
filtered_max AS (
    SELECT m.*
    FROM   monthly_max m
    JOIN  (
        SELECT
            customer_id,
            strftime('%Y-%m', MIN(txn_date)) AS first_month
        FROM "customer_transactions"
        GROUP BY customer_id
    ) f
      ON f.customer_id = m.customer_id
    WHERE m.month <> f.first_month
),
/* 9.  sum the monthly maxima across all customers             */
final_totals AS (
    SELECT
        month,
        SUM(max_avg_30) AS total_max_avg_30
    FROM filtered_max
    GROUP BY month
)
SELECT
    month,
    ROUND(total_max_avg_30,4) AS total_max_avg_30
FROM final_totals
ORDER BY month;