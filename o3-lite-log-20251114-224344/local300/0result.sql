WITH RECURSIVE
/* -------------------------------------------------
   1. Produce one row for every calendar day that
      falls between each customer’s first and last
      transaction dates
--------------------------------------------------*/
date_span AS (
    SELECT
        customer_id,
        DATE(MIN(txn_date))               AS txn_date,
        DATE(MAX(txn_date))               AS end_date
    FROM customer_transactions
    GROUP BY customer_id
    
    UNION ALL
    
    SELECT
        customer_id,
        DATE(txn_date,'+1 day')           AS txn_date,
        end_date
    FROM date_span
    WHERE txn_date < end_date
),

/* -------------------------------------------------
   2. Net movement (deposit = +, anything else = –)
      for every customer on every calendar day
--------------------------------------------------*/
daily_movements AS (
    SELECT
        d.customer_id,
        d.txn_date,
        COALESCE(SUM(
            CASE 
                WHEN t.txn_type = 'deposit' THEN  t.txn_amount   -- money in
                ELSE                              -t.txn_amount  -- money out
            END
        ),0)                                   AS daily_net
    FROM date_span d
    LEFT JOIN customer_transactions t
           ON t.customer_id = d.customer_id
          AND DATE(t.txn_date) = d.txn_date
    GROUP BY d.customer_id, d.txn_date
),

/* -------------------------------------------------
   3. Recursively calculate daily balances.
      If the balance would fall below 0, use 0.
--------------------------------------------------*/
balances AS (
    -- Anchor: first calendar day per customer
    SELECT
        dm.customer_id,
        dm.txn_date,
        dm.daily_net,
        CASE WHEN dm.daily_net < 0 THEN 0 ELSE dm.daily_net END AS daily_balance
    FROM daily_movements dm
    WHERE dm.txn_date = (
        SELECT MIN(txn_date)
        FROM daily_movements x
        WHERE x.customer_id = dm.customer_id
    )
    
    UNION ALL
    
    -- Recursive part: walk forward one day at a time
    SELECT
        dm.customer_id,
        dm.txn_date,
        dm.daily_net,
        CASE
            WHEN b.daily_balance + dm.daily_net < 0
                 THEN 0
                 ELSE b.daily_balance + dm.daily_net
        END                                        AS daily_balance
    FROM balances        b
    JOIN daily_movements dm
      ON dm.customer_id = b.customer_id
     AND dm.txn_date    = DATE(b.txn_date,'+1 day')
),

/* -------------------------------------------------
   4. For each customer & month, find the highest
      daily balance achieved during that month
--------------------------------------------------*/
month_max AS (
    SELECT
        customer_id,
        STRFTIME('%Y-%m', txn_date)   AS month,
        MAX(daily_balance)            AS max_daily_balance
    FROM balances
    GROUP BY customer_id, month
),

/* -------------------------------------------------
   5. Sum the per-customer monthly maxima to obtain
      the monthly total required by the question
--------------------------------------------------*/
monthly_total AS (
    SELECT
        month,
        SUM(max_daily_balance) AS total_max_balance
    FROM month_max
    GROUP BY month
)

SELECT
    month,
    total_max_balance
FROM monthly_total
ORDER BY month;