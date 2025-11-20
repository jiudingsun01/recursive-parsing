WITH
/* -----------------------------------------------------------------
1. Work out the first day of each transaction’s month so it can be
   used as a common key (month_start = YYYY-MM-01)
------------------------------------------------------------------*/
txn_months AS (
    SELECT
        customer_id,
        DATE(txn_date)                                           AS txn_dt,
        DATE(strftime('%Y-%m-01', txn_date))                    AS month_start
    FROM customer_transactions
),
/* -----------------------------------------------------------------
2. For every customer find the first and last months in which
   ANY activity occurred – these will be the bounds for the date
   series we are about to build
------------------------------------------------------------------*/
cust_bounds AS (
    SELECT
        customer_id,
        MIN(month_start) AS min_month,
        MAX(month_start) AS max_month
    FROM txn_months
    GROUP BY customer_id
),
/* -----------------------------------------------------------------
3. Build a complete, gap-free list of months for every customer
   (recursive CTE that walks month by month from min_month to max_month)
------------------------------------------------------------------*/
months_recursive(customer_id , month_start , max_month) AS (
    SELECT  customer_id ,
            min_month ,
            max_month
    FROM    cust_bounds
    UNION ALL
    SELECT  customer_id ,
            DATE(month_start , '+1 month') ,
            max_month
    FROM    months_recursive
    WHERE   DATE(month_start , '+1 month') <= max_month
),
all_months AS (
    SELECT customer_id , month_start
    FROM   months_recursive
),
/* -----------------------------------------------------------------
4. Work out the net change (credits – debits) for every customer
   in every month
   * assumption:  txn_type = 'deposit'  => +amount
                  any other txn_type    => –amount
------------------------------------------------------------------*/
monthly_change AS (
    SELECT
        customer_id,
        DATE(strftime('%Y-%m-01', txn_date))                    AS month_start,
        SUM(
            CASE 
                WHEN LOWER(txn_type) = 'deposit' THEN  txn_amount
                ELSE                               -1 * txn_amount
            END
        )                                                       AS monthly_change
    FROM customer_transactions
    GROUP BY customer_id , month_start
),
/* -----------------------------------------------------------------
5. Combine the full month list (even where no activity) with the
   calculated monthly changes – missing months get change = 0
------------------------------------------------------------------*/
customer_calendar AS (
    SELECT
        m.customer_id,
        m.month_start,
        COALESCE(mc.monthly_change , 0) AS monthly_change
    FROM   all_months AS m
    LEFT JOIN monthly_change AS mc
           ON  mc.customer_id = m.customer_id
           AND mc.month_start = m.month_start
),
/* -----------------------------------------------------------------
6. Calculate closing (cumulative) balance at the end of each month
------------------------------------------------------------------*/
balance_calc AS (
    SELECT
        customer_id,
        month_start,
        DATE(month_start , '+1 month' , '-1 day') AS month_end_date,
        monthly_change,
        SUM(monthly_change) OVER (
            PARTITION BY customer_id
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS closing_balance
    FROM customer_calendar
)
/* -----------------------------------------------------------------
7. Final output
------------------------------------------------------------------*/
SELECT
    customer_id,
    month_start        AS month_open_date,
    month_end_date,
    monthly_change,
    closing_balance
FROM balance_calc
ORDER BY customer_id , month_start;