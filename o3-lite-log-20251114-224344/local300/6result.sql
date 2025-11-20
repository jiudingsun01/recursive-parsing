WITH RECURSIVE
/* 1. work out each customer's first and last transaction dates */
cust_span AS (
    SELECT  customer_id,
            DATE(MIN(txn_date)) AS start_dt,
            DATE(MAX(txn_date)) AS end_dt
    FROM    customer_transactions
    GROUP BY customer_id
),
/* 2. create a complete daily calendar per customer */
date_series AS (
    SELECT  customer_id,
            start_dt                                        AS dt,
            end_dt
    FROM    cust_span
    UNION ALL
    SELECT  customer_id,
            DATE(dt,'+1 day')                              AS dt,
            end_dt
    FROM    date_series
    WHERE   DATE(dt,'+1 day') <= end_dt
),
/* 3. daily net movement (deposit = + , anything else = –) */
daily_net AS (
    SELECT  customer_id,
            DATE(txn_date)                                 AS dt,
            SUM(
                CASE 
                     WHEN LOWER(txn_type) = 'deposit'      THEN  txn_amount
                     ELSE                                        -txn_amount
                END
            )                                              AS net_move
    FROM    customer_transactions
    GROUP BY customer_id, DATE(txn_date)
),
/* 4. join calendar to movements – fill missing days with 0 */
all_days AS (
    SELECT  s.customer_id,
            s.dt,
            COALESCE(n.net_move,0)                         AS net_move
    FROM    date_series  AS s
    LEFT JOIN daily_net  AS n
           ON n.customer_id = s.customer_id
          AND n.dt         = s.dt
),
/* 5. running balance, clipping negatives to zero */
daily_bal AS (
    SELECT  customer_id,
            dt,
            CASE 
                 WHEN running_bal < 0 THEN 0
                 ELSE                      running_bal
            END                                           AS balance
    FROM   (
            SELECT  customer_id,
                    dt,
                    SUM(net_move) OVER (
                        PARTITION BY customer_id
                        ORDER BY      dt
                        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                    )                                     AS running_bal
            FROM    all_days
    )
),
/* 6. each customer's maximum daily balance per month */
cust_month_max AS (
    SELECT  customer_id,
            STRFTIME('%Y-%m',dt)                          AS month,
            MAX(balance)                                  AS max_bal
    FROM    daily_bal
    GROUP BY customer_id, month
)
/* 7. monthly total: sum of those maxima over all customers */
SELECT  month,
        ROUND(SUM(max_bal),4)                             AS monthly_total_max_balance
FROM    cust_month_max
GROUP BY month
ORDER BY month;