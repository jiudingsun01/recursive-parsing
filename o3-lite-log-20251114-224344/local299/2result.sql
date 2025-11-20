WITH
/* 1. net movement (deposit +, others -) for every customer-day */
daily_net AS (
    SELECT
        customer_id,
        DATE(txn_date) AS txn_date,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit' THEN  txn_amount
                ELSE                       -txn_amount
            END
        ) AS daily_net
    FROM customer_transactions
    GROUP BY customer_id, DATE(txn_date)
),

/* 2. first and last transaction date for every customer */
cust_range AS (
    SELECT
        customer_id,
        MIN(DATE(txn_date)) AS start_date,
        MAX(DATE(txn_date)) AS end_date
    FROM customer_transactions
    GROUP BY customer_id
),

/* 3. day-by-day calendar per customer */
calendar AS (
    WITH RECURSIVE cal(customer_id, txn_date) AS (
        SELECT
            customer_id,
            start_date
        FROM cust_range
        UNION ALL
        SELECT
            cal.customer_id,
            DATE(cal.txn_date, '+1 day')
        FROM cal
        JOIN cust_range r
          ON cal.customer_id = r.customer_id
        WHERE DATE(cal.txn_date, '+1 day') <= r.end_date
    )
    SELECT * FROM cal
),

/* 4. plug in daily net movement (0 if no txn that day) */
daily_data AS (
    SELECT
        c.customer_id,
        c.txn_date,
        COALESCE(dn.daily_net, 0) AS daily_net
    FROM calendar c
    LEFT JOIN daily_net dn
           ON dn.customer_id = c.customer_id
          AND dn.txn_date    = c.txn_date
),

/* 5. running balance and row number */
running AS (
    SELECT
        customer_id,
        txn_date,
        SUM(daily_net) OVER (
            PARTITION BY customer_id
            ORDER BY     txn_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_balance,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY     txn_date
        ) AS rn
    FROM daily_data
),

/* 6. 30-day rolling average balance (negative values floored to 0) */
rolling_avg AS (
    SELECT
        customer_id,
        txn_date,
        CASE
            WHEN rn >= 30 THEN
                 MAX(0,
                     AVG(running_balance) OVER (
                         PARTITION BY customer_id
                         ORDER BY     txn_date
                         ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
                     )
                 )
        END AS avg_30d
    FROM running
),

/* 7. maximum 30-day average per customer-month */
monthly_max AS (
    SELECT
        customer_id,
        SUBSTR(txn_date, 1, 7) AS month,          -- YYYY-MM
        MAX(avg_30d)           AS max_avg_30d
    FROM rolling_avg
    WHERE avg_30d IS NOT NULL
    GROUP BY customer_id, SUBSTR(txn_date, 1, 7)
),

/* 8. baseline (first) month for each customer */
baseline AS (
    SELECT
        customer_id,
        SUBSTR(MIN(DATE(txn_date)), 1, 7) AS baseline_month
    FROM customer_transactions
    GROUP BY customer_id
),

/* 9. exclude each customer’s baseline month */
filtered AS (
    SELECT m.*
    FROM   monthly_max m
    JOIN   baseline   b
      ON   m.customer_id = b.customer_id
    WHERE  m.month <> b.baseline_month
)

/* 10. final result: sum of monthly maxima across all customers */
SELECT
    month,
    ROUND(SUM(max_avg_30d), 4) AS total_max_30d_avg_balance
FROM filtered
GROUP BY month
ORDER BY month;