WITH RECURSIVE
/* -----------------------------------------------------------
1. add a signed amount (+ for deposits, – for withdrawals)
----------------------------------------------------------- */
txns AS (
    SELECT
        "customer_id",
        DATE("txn_date")                                            AS txn_date,
        DATE(SUBSTR("txn_date",1,7) || '-01')                       AS month_start,
        CASE
            WHEN LOWER("txn_type") = 'deposit'    THEN  "txn_amount"
            WHEN LOWER("txn_type") = 'withdrawal' THEN - "txn_amount"
            ELSE 0
        END                                                         AS signed_amount
    FROM   "customer_transactions"
),
/* -----------------------------------------------------------
2. overall date boundaries (first and last month in the table)
----------------------------------------------------------- */
bounds AS (
    SELECT
        MIN(month_start) AS min_month,
        MAX(month_start) AS max_month
    FROM txns
),
/* -----------------------------------------------------------
3. generate a complete, gap-free list of months
----------------------------------------------------------- */
month_series(month_start) AS (
      SELECT min_month FROM bounds
      UNION ALL
      SELECT DATE(month_start,'+1 month')
      FROM   month_series
      WHERE  month_start < (SELECT max_month FROM bounds)
),
/* -----------------------------------------------------------
4. every customer paired with every month in the series
----------------------------------------------------------- */
customers AS (
    SELECT DISTINCT "customer_id"
    FROM   "customer_transactions"
),
cust_months AS (
    SELECT c.customer_id, m.month_start
    FROM   customers c
    CROSS  JOIN month_series m
),
/* -----------------------------------------------------------
5. net change per customer-month
----------------------------------------------------------- */
monthly_change AS (
    SELECT
        customer_id,
        month_start,
        SUM(signed_amount) AS monthly_change
    FROM   txns
    GROUP  BY customer_id, month_start
),
/* -----------------------------------------------------------
6. merge calendar with actual data (missing months → 0 change)
----------------------------------------------------------- */
combined AS (
    SELECT
        cm.customer_id,
        cm.month_start,
        COALESCE(mc.monthly_change,0) AS monthly_change
    FROM   cust_months cm
    LEFT   JOIN monthly_change mc
           ON  mc.customer_id = cm.customer_id
           AND mc.month_start  = cm.month_start
),
/* -----------------------------------------------------------
7. running balance (month-end closing balance)
----------------------------------------------------------- */
result AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', month_start)                              AS month,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY   month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                           AS closing_balance
    FROM combined
)

SELECT
    customer_id,
    month,
    monthly_change,
    closing_balance
FROM   result
ORDER  BY customer_id, month;