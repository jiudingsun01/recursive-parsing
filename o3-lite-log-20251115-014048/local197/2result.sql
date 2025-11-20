WITH top_customers AS (          -- 1. 10 customers who paid the most in total
    SELECT customer_id
    FROM (
        SELECT customer_id,
               SUM(amount) AS total_paid
        FROM payment
        GROUP BY customer_id
        ORDER BY total_paid DESC
        LIMIT 10
    )
),
monthly_totals AS (              -- 2. Monthly sums for those customers
    SELECT  p.customer_id,
            strftime('%Y-%m', p.payment_date) AS month,
            SUM(p.amount)                      AS month_total
    FROM    payment p
    JOIN    top_customers tc
           ON tc.customer_id = p.customer_id
    GROUP BY p.customer_id,
             month
),
month_diffs AS (                 -- 3. Month-over-month absolute differences
    SELECT  customer_id,
            month,
            ABS(month_total
                - LAG(month_total) OVER (PARTITION BY customer_id
                                          ORDER BY month)) AS diff
    FROM    monthly_totals
)
SELECT  md.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        md.month                            AS month_of_max_change,
        ROUND(md.diff, 2)                   AS max_monthly_difference
FROM    month_diffs md
JOIN    customer c
       ON c.customer_id = md.customer_id
WHERE   md.diff IS NOT NULL                 -- skip the first month (no previous month)
ORDER BY md.diff DESC                       -- 4. pick the largest change
LIMIT 1;