WITH RECURSIVE
/* 1.  Signed value for every transaction                     */
txn AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        CASE
            WHEN LOWER(txn_type) = 'deposit' THEN  txn_amount   -- deposits add to balance
            ELSE                            -txn_amount         -- all other types subtract
        END AS net_amount
    FROM customer_transactions
),

/* 2.  Collapse multiple transactions that fall on the same day */
daily_delta AS (
    SELECT
        customer_id,
        txn_date,
        SUM(net_amount) AS net_amount
    FROM txn
    GROUP BY customer_id, txn_date
),

/* 3.  Earliest and latest txn date per customer                */
date_ranges AS (
    SELECT
        customer_id,
        MIN(txn_date) AS min_date,
        MAX(txn_date) AS max_date
    FROM daily_delta
    GROUP BY customer_id
),

/* 4.  Build daily calendar for each customer                   */
dates(customer_id, d, max_date) AS (
      SELECT
          customer_id,
          min_date,
          max_date
      FROM date_ranges
      UNION ALL
      SELECT
          customer_id,
          DATE(d,'+1 day'),
          max_date
      FROM dates
      WHERE DATE(d,'+1 day') <= max_date
),

all_days AS (
    SELECT
        customer_id,
        d AS txn_date
    FROM dates
),

/* 5.  Running cumulative balance                               */
daily_cum AS (
    SELECT
        ad.customer_id,
        ad.txn_date,
        SUM(COALESCE(dd.net_amount,0)) OVER (
            PARTITION BY ad.customer_id
            ORDER BY ad.txn_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_balance
    FROM all_days AS ad
    LEFT JOIN daily_delta AS dd
           ON ad.customer_id = dd.customer_id
          AND ad.txn_date    = dd.txn_date
),

/* 6.  Negative balances reset to zero                          */
daily_balances AS (
    SELECT
        customer_id,
        txn_date,
        CASE WHEN cumulative_balance < 0 THEN 0
             ELSE cumulative_balance
        END AS daily_balance
    FROM daily_cum
),

/* 7.  Maximum daily balance each month per customer            */
monthly_customer_max AS (
    SELECT
        customer_id,
        strftime('%Y-%m', txn_date) AS month,
        MAX(daily_balance)          AS max_balance
    FROM daily_balances
    GROUP BY customer_id, month
),

/* 8.  Monthly sum of these maxima across all customers         */
monthly_total AS (
    SELECT
        month,
        SUM(max_balance) AS total_max_balance
    FROM monthly_customer_max
    GROUP BY month
)

/* 9.  Final output                                             */
SELECT
    month,
    total_max_balance
FROM monthly_total
ORDER BY month;