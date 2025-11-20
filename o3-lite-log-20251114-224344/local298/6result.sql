WITH
-- 1.  Add a sign to every transaction (+ for deposits, – for any other type)
txns AS (
    SELECT
        customer_id,
        DATE(txn_date)                              AS txn_date,
        LOWER(txn_type)                             AS txn_type,
        CASE 
            WHEN LOWER(txn_type) = 'deposit' THEN txn_amount
            ELSE -1 * txn_amount                   -- treat any non-deposit as a debit
        END                                         AS signed_amount
    FROM customer_transactions
),

-- 2.  List of all customers that ever appeared in the transactions table
customers AS (
    SELECT DISTINCT customer_id FROM txns
),

-- 3.  All calendar months present in the data (taken as the 1st of month)
months AS (
    SELECT DISTINCT DATE(strftime('%Y-%m-01', txn_date)) AS month_start
    FROM txns
),

-- 4.  For every customer-month pair, work out the balance **up to the end of the
--     previous month** (i.e. all transactions strictly before month_start),
--     then replace negative balances with 0
balances AS (
    SELECT
        m.month_start,
        c.customer_id,
        CASE 
            WHEN COALESCE((
                   SELECT SUM(signed_amount)
                   FROM txns t
                   WHERE t.customer_id = c.customer_id
                     AND t.txn_date < m.month_start
                 ),0) < 0
            THEN 0
            ELSE COALESCE((
                   SELECT SUM(signed_amount)
                   FROM txns t
                   WHERE t.customer_id = c.customer_id
                     AND t.txn_date < m.month_start
                 ),0)
        END                                         AS balance
    FROM months m
    CROSS JOIN customers c
),

-- 5.  Aggregate customer balances to a single figure per month
total_balances AS (
    SELECT
        month_start,
        SUM(balance) AS total_balance
    FROM balances
    GROUP BY month_start
),

-- 6.  Identify the very first month (used only as a baseline)
first_month AS (
    SELECT MIN(month_start) AS first_month FROM months
)

-- 7.  Return required months (excluding the first one) in ascending order
SELECT
    strftime('%Y-%m', month_start) AS month,
    total_balance
FROM total_balances
WHERE month_start > (SELECT first_month FROM first_month)   -- drop the earliest month
ORDER BY month_start;