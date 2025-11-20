WITH top_customers AS (
    /* 1. Identify the 10 customers who have paid the most in total */
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
monthly_totals AS (
    /* 2. For those customers, calculate their total payment per month (YYYY-MM) */
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS month,
        SUM(amount) AS month_amount
    FROM payment
    WHERE customer_id IN (SELECT customer_id FROM top_customers)
    GROUP BY customer_id, month
),
monthly_diff AS (
    /* 3. Compute month-over-month absolute differences per customer */
    SELECT
        customer_id,
        month,
        ABS(month_amount 
            - LAG(month_amount) OVER (PARTITION BY customer_id ORDER BY month)
        ) AS diff
    FROM monthly_totals
)
SELECT
    customer_id,
    month              AS change_month,
    ROUND(diff, 2)     AS difference
FROM monthly_diff
WHERE diff IS NOT NULL          -- exclude the first month for each customer
ORDER BY diff DESC              -- largest change first
LIMIT 1;                        -- take the maximum