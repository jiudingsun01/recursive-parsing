WITH top_customers AS (
    /* 1. Identify the 10 customers who have paid the most in total */
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
monthly_totals AS (
    /* 2. Compute each top customer's total payment per month (YYYY-MM) */
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS month,
        SUM(amount) AS month_total
    FROM payment
    WHERE customer_id IN (SELECT customer_id FROM top_customers)
    GROUP BY customer_id, month
),
monthly_diffs AS (
    /* 3. Calculate month-over-month differences for each customer */
    SELECT
        customer_id,
        month,
        month_total,
        month_total 
          - LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month) AS diff
    FROM monthly_totals
)
SELECT
    customer_id,
    month,
    ROUND(ABS(diff), 2) AS difference
FROM monthly_diffs
WHERE diff IS NOT NULL
ORDER BY ABS(diff) DESC
LIMIT 1;