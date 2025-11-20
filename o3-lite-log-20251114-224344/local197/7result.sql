WITH top_customers AS (                -- 1. 10 customers who paid the most in total
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
monthly_totals AS (                    -- 2. monthly payment totals for those customers
    SELECT p.customer_id,
           DATE(p.payment_date, 'start of month') AS month,   -- first day of the month
           SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN top_customers AS t
         ON t.customer_id = p.customer_id
    GROUP BY p.customer_id, month
),
month_diffs AS (                       -- 3. month-over-month absolute differences
    SELECT  m2.customer_id,
            m2.month,                                     -- the LATER month
            ABS(m2.month_total - m1.month_total) AS diff  -- change from previous month
    FROM monthly_totals AS m2
    JOIN monthly_totals AS m1
         ON  m2.customer_id = m1.customer_id
         AND m2.month = DATE(m1.month, '+1 month')        -- consecutive months
)
SELECT  md.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        strftime('%Y-%m', md.month)       AS month,       -- show month in YYYY-MM format
        ROUND(md.diff, 2)                 AS max_diff     -- rounded to 2 decimals
FROM    month_diffs AS md
JOIN    customer  AS c  ON c.customer_id = md.customer_id
ORDER BY md.diff DESC
LIMIT 1;