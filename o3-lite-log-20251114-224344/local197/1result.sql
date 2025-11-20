WITH top_customers AS (          -- 1. ten customers who paid the most in total
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
monthly_payments AS (            -- 2. monthly totals for those customers
    SELECT  p.customer_id,
            strftime('%Y-%m', p.payment_date) AS year_month,
            SUM(p.amount) AS month_total
    FROM    payment AS p
    JOIN    top_customers tc
            ON p.customer_id = tc.customer_id
    GROUP BY p.customer_id, year_month
),
month_diffs AS (                 -- 3. month-over-month differences
    SELECT  mp.customer_id,
            mp.year_month,                       -- the *current* month
            mp.month_total -
            LAG(mp.month_total) OVER (PARTITION BY mp.customer_id
                                       ORDER BY mp.year_month) AS diff
    FROM    monthly_payments mp
),
abs_changes AS (                 -- 4. absolute value of the differences
    SELECT  customer_id,
            year_month,
            ROUND(ABS(diff), 2) AS abs_diff
    FROM    month_diffs
    WHERE   diff IS NOT NULL
)
SELECT  ac.customer_id,
        (c.first_name || ' ' || c.last_name) AS customer_name,
        ac.year_month      AS month,
        ac.abs_diff        AS difference
FROM    abs_changes ac
JOIN    customer c
       ON c.customer_id = ac.customer_id
ORDER BY ac.abs_diff DESC, ac.customer_id
LIMIT 1;