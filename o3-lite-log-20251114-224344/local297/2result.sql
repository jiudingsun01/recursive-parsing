WITH monthly_net AS (
    /* 1. work out the net movement (deposit-withdrawal) for the first
       day of every month for each customer                         */
    SELECT
        customer_id,
        /* first day of the month of the transaction */
        date(substr(txn_date,1,7)||'-01')         AS month_start,
        SUM(
            CASE
                WHEN lower(txn_type) = 'deposit'       THEN  txn_amount   -- deposits are positive
                ELSE                                    -txn_amount       -- withdrawals are negative
            END
        )                                            AS monthly_net
    FROM customer_transactions
    GROUP BY customer_id, month_start
),
closing_balances AS (
    /* 2. cumulative (closing) balance at the end of every month     */
    SELECT
        customer_id,
        month_start,
        SUM(monthly_net) OVER (
            PARTITION BY customer_id
            ORDER BY      month_start
        ) AS closing_balance
    FROM monthly_net
),
growth_calc AS (
    /* 3. previous month’s balance to measure growth                 */
    SELECT
        customer_id,
        month_start,
        closing_balance,
        LAG(closing_balance) OVER (
            PARTITION BY customer_id
            ORDER BY      month_start
        ) AS prev_closing
    FROM closing_balances
),
latest_month AS (
    /* 4. keep only the most recent month per customer and work
          out the growth rate described in the question             */
    SELECT
        customer_id,
        month_start,
        closing_balance,
        prev_closing,
        CASE
            WHEN prev_closing IS NULL          THEN NULL                     -- no previous month
            WHEN prev_closing = 0              THEN closing_balance * 100.0  -- special rule
            ELSE (closing_balance - prev_closing) * 100.0 / prev_closing
        END AS growth_rate,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY month_start DESC
        ) AS rn
    FROM growth_calc
)
SELECT
    /* 5. percentage of customers whose latest month grew > 5 % */
    ROUND(
        SUM(CASE WHEN rn = 1 AND growth_rate > 5  THEN 1 ELSE 0 END) * 100.0
        /
        SUM(CASE WHEN rn = 1                       THEN 1 ELSE 0 END)
    , 4) AS percentage_of_customers_above_5
FROM latest_month;