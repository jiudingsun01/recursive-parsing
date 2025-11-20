WITH RECURSIVE
    /* 1.  Standardise every transaction: deposits = +ve, others = -ve */
    txn AS (
        SELECT
            customer_id,
            DATE(txn_date) AS txn_date,
            CASE 
                WHEN LOWER(txn_type) = 'deposit' THEN txn_amount
                ELSE -txn_amount
            END AS amount
        FROM customer_transactions
    ),

    /* 2.  Earliest and latest months present in the data              */
    date_bounds AS (
        SELECT
            DATE(substr(MIN(txn_date),1,7) || '-01') AS min_month_start,
            DATE(substr(MAX(txn_date),1,7) || '-01') AS max_month_start
        FROM txn
    ),

    /* 3.  All distinct customers in the data                          */
    customers AS (
        SELECT DISTINCT customer_id
        FROM txn
    ),

    /* 4.  Generate every 1st-of-month date between the min and max    */
    months(month_start) AS (
        SELECT min_month_start
        FROM   date_bounds
        UNION ALL
        SELECT DATE(month_start, '+1 month')
        FROM   months, date_bounds
        WHERE  month_start < max_month_start
    ),

    /* 5.  Running balance for every customer as at each month start   */
    customer_balances AS (
        SELECT
            m.month_start,
            c.customer_id,
            COALESCE(SUM(t.amount),0) AS balance
        FROM   months      AS m
        CROSS JOIN customers AS c
        LEFT  JOIN txn      AS t
               ON  t.customer_id = c.customer_id
               AND t.txn_date   < m.month_start      -- balance up to (but not incl) that day
        GROUP BY m.month_start, c.customer_id
    ),

    /* 6.  Replace negative balances with zero                         */
    customer_balances_nonneg AS (
        SELECT
            month_start,
            CASE WHEN balance < 0 THEN 0 ELSE balance END AS balance
        FROM   customer_balances
    ),

    /* 7.  Aggregate to total balance across all customers             */
    total_balance AS (
        SELECT
            month_start,
            SUM(balance) AS total_balance
        FROM   customer_balances_nonneg
        GROUP BY month_start
    )

/* 8.  Return every month except the very first baseline month         */
SELECT
    month_start AS month,
    total_balance
FROM   total_balance
WHERE  month_start > (SELECT min_month_start FROM date_bounds)   -- exclude first month
ORDER BY month_start;