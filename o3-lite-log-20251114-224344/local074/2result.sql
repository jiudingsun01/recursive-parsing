WITH
-- 1.  Find the first and last month in the data for every customer
cust_min_max AS (
    SELECT
        customer_id,
        /* convert the YYYY-MM-DD string to the first day of the month */
        date(substr(MIN(txn_date),1,7) || '-01') AS first_month,
        date(substr(MAX(txn_date),1,7) || '-01') AS last_month
    FROM customer_transactions
    GROUP BY customer_id
),

-- 2.  Build a month–by–month calendar for every customer
cust_calendar AS (
    -- anchor row
    SELECT
        customer_id,
        first_month   AS month_start,
        last_month    AS month_end
    FROM cust_min_max
    UNION ALL
    -- recursive part: add one month until the last month is reached
    SELECT
        customer_id,
        date(month_start, '+1 month'),
        month_end
    FROM cust_calendar
    WHERE date(month_start, '+1 month') <= month_end
),

-- 3.  Net change for each customer in each calendar month
month_changes AS (
    SELECT
        customer_id,
        substr(txn_date,1,7)              AS month_yyyy_mm,
        SUM(
            CASE
                WHEN lower(txn_type) = 'deposit' THEN  txn_amount    -- money in
                ELSE                         -txn_amount            -- money out
            END
        ) AS monthly_change
    FROM customer_transactions
    GROUP BY customer_id, substr(txn_date,1,7)
),

-- 4.  Put the calendar and the changes together (0 when no activity)
calendar_with_changes AS (
    SELECT
        c.customer_id,
        substr(c.month_start,1,7) AS month_yyyy_mm,
        COALESCE(m.monthly_change,0) AS monthly_change
    FROM cust_calendar  c
    LEFT JOIN month_changes m
           ON m.customer_id   = c.customer_id
          AND m.month_yyyy_mm = substr(c.month_start,1,7)
)

-- 5.  Calculate the running (closing) balance
SELECT
    customer_id,
    month_yyyy_mm                                   AS month,
    monthly_change,
    SUM(monthly_change)
        OVER (PARTITION BY customer_id
              ORDER BY month_yyyy_mm)               AS closing_balance
FROM calendar_with_changes
ORDER BY customer_id, month_yyyy_mm;