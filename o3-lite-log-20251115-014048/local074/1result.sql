WITH
/* 1.  Net movement per customer for every month in which a
        transaction actually occurred                                   */
monthly_changes AS (
    SELECT
        customer_id,
        DATE(txn_date,'start of month')          AS month_start,
        SUM(
              CASE
                  WHEN LOWER(txn_type) = 'deposit'    THEN  txn_amount
                  /* anything that is not a deposit is treated as a withdrawal */
                  ELSE                               -txn_amount
              END
        )                                         AS monthly_change
    FROM customer_transactions
    GROUP BY customer_id,
             DATE(txn_date,'start of month')
),

/* 2.  Identify each customer’s first and last months so we can build a
        complete, gap-free calendar for them                             */
cust_month_bounds AS (
    SELECT
        customer_id,
        DATE(MIN(txn_date),'start of month')  AS first_month,
        DATE(MAX(txn_date),'start of month')  AS last_month
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3.  Recursively build every month between first_month and last_month
        (inclusive) for every customer                                   */
month_sequence(customer_id, month_start, last_month) AS (
    SELECT
        customer_id,
        first_month,
        last_month
    FROM cust_month_bounds

    UNION ALL

    SELECT
        customer_id,
        DATE(month_start,'+1 month'),
        last_month
    FROM month_sequence
    WHERE DATE(month_start,'+1 month') <= last_month
),

/* 4.  Attach the net change figure (or 0 if no activity) to every
        month in the complete calendar                                   */
calendar_with_changes AS (
    SELECT
        ms.customer_id,
        ms.month_start,
        COALESCE(mc.monthly_change,0) AS monthly_change
    FROM month_sequence            AS ms
    LEFT JOIN monthly_changes      AS mc
           ON  mc.customer_id = ms.customer_id
           AND mc.month_start  = ms.month_start
)

/* 5.  Final report: monthly change and the running (closing) balance    */
SELECT
    customer_id,
    strftime('%Y-%m',month_start)               AS month,
    monthly_change,
    ROUND(
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ), 4
    )                                           AS closing_balance
FROM calendar_with_changes
ORDER BY customer_id,
         month_start;