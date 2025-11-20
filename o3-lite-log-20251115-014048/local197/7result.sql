WITH top_customers AS (
    /* 1. Top 10 customers by total payments */
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
monthly_totals AS (
    /* 2. Monthly payment totals for those customers */
    SELECT p.customer_id,
           strftime('%Y-%m', p.payment_date) AS year_month,
           SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN top_customers AS tc
      ON p.customer_id = tc.customer_id
    GROUP BY p.customer_id,
             year_month
),
monthly_diffs AS (
    /* 3. Month-over-month differences */
    SELECT customer_id,
           year_month,
           ROUND(ABS(month_total 
                - LAG(month_total) OVER (PARTITION BY customer_id
                                         ORDER BY year_month)), 2) AS diff
    FROM monthly_totals
)
SELECT customer_id,
       year_month AS month_with_max_change,
       diff AS max_monthly_difference
FROM monthly_diffs
WHERE diff IS NOT NULL
ORDER BY diff DESC
LIMIT 1;