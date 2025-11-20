/* -----------------------------------------------------------
   1. Build a calendar of every day that exists between the
      very first and very last transaction recorded
----------------------------------------------------------- */
WITH date_limits AS (
    SELECT 
        MIN("txn_date") AS min_date,
        MAX("txn_date") AS max_date
    FROM "customer_transactions"
),

/* Recursive list of all calendar dates in the data-set */
calendar_dates(date) AS (
    SELECT min_date
    FROM   date_limits
    UNION ALL
    SELECT date(date, '+1 day')
    FROM   calendar_dates, date_limits
    WHERE  date(calendar_dates.date, '+1 day') <= max_date
),

/* -----------------------------------------------------------
   2. Work out the active date span for every customer
----------------------------------------------------------- */
cust_span AS (
    SELECT 
        "customer_id",
        MIN("txn_date") AS start_date,
        MAX("txn_date") AS end_date
    FROM   "customer_transactions"
    GROUP  BY "customer_id"
),

/* -----------------------------------------------------------
   3. Create a row for every customer on every day
      between their first and last transaction date
----------------------------------------------------------- */
cust_calendar AS (
    SELECT 
        c."customer_id",
        d.date           AS calendar_date
    FROM   cust_span          AS c
    JOIN   calendar_dates     AS d
           ON d.date BETWEEN c.start_date AND c.end_date
),

/* -----------------------------------------------------------
   4. Work out the net change ( + for deposits, – for others )
      for every customer on every transaction date
----------------------------------------------------------- */
daily_change AS (
    SELECT
        "customer_id",
        "txn_date"       AS calendar_date,
        SUM(
            CASE 
                WHEN "txn_type" = 'deposit'              THEN  "txn_amount"
                WHEN "txn_type" IN ('withdrawal','purchase') THEN - "txn_amount"
                ELSE 0
            END
        ) AS net_change
    FROM   "customer_transactions"
    GROUP  BY "customer_id", "txn_date"
),

/* -----------------------------------------------------------
   5. Combine the calendar with the daily change table,
      fill missing days with zero change
----------------------------------------------------------- */
cust_daily AS (
    SELECT
        cc."customer_id",
        cc."calendar_date",
        COALESCE(dc.net_change, 0) AS net_change
    FROM   cust_calendar AS cc
    LEFT   JOIN daily_change AS dc
           ON  cc."customer_id"   = dc."customer_id"
           AND cc."calendar_date" = dc."calendar_date"
),

/* -----------------------------------------------------------
   6. Running balance for every customer.
      Any day whose running balance would be negative is
      floored to 0 (no overdrafts allowed)
----------------------------------------------------------- */
running_balances AS (
    SELECT
        customer_id,
        calendar_date,
        -- cumulative sum of daily net changes
        SUM(net_change) OVER (
            PARTITION BY customer_id
            ORDER BY calendar_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS raw_balance
    FROM   cust_daily
),
daily_balances AS (
    SELECT
        customer_id,
        calendar_date,
        CASE 
            WHEN raw_balance < 0 THEN 0 
            ELSE raw_balance 
        END AS daily_balance
    FROM   running_balances
),

/* -----------------------------------------------------------
   7. For every customer & month take the highest daily balance
----------------------------------------------------------- */
monthly_customer_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', calendar_date) AS month,
        MAX(daily_balance)               AS max_daily_balance
    FROM   daily_balances
    GROUP  BY customer_id, month
)

/* -----------------------------------------------------------
   8. Sum those per-customer monthly maxima to get the
      total “peak” balance per month across all customers
----------------------------------------------------------- */
SELECT
    month,
    SUM(max_daily_balance) AS total_max_balance
FROM   monthly_customer_max
GROUP  BY month
ORDER  BY month;