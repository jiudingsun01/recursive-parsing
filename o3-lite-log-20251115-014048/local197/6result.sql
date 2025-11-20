WITH top_customers AS (          -- 1. ten biggest spenders overall
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
monthly_payments AS (            -- 2. monthly payment totals for those customers
    SELECT p.customer_id,
           strftime('%Y-%m', p.payment_date) AS month,
           SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN top_customers AS t
      ON p.customer_id = t.customer_id
    GROUP BY p.customer_id, month
),
monthly_changes AS (             -- 3. month-over-month differences
    SELECT customer_id,
           month,
           month_total,
           LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month) AS prev_month_total
    FROM monthly_payments
),
abs_diffs AS (                   -- 4. absolute differences, skip first month
    SELECT customer_id,
           month,
           ROUND(ABS(month_total - prev_month_total), 2) AS diff
    FROM monthly_changes
    WHERE prev_month_total IS NOT NULL
)
SELECT a.customer_id,
       c.first_name || ' ' || c.last_name AS customer_name,
       a.month,
       a.diff AS difference
FROM abs_diffs AS a
JOIN customer AS c
  ON a.customer_id = c.customer_id
ORDER BY a.diff DESC
LIMIT 1;