WITH top_customers AS (          -- 1. top 10 customers by total payments
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
monthly_totals AS (              -- 2. monthly payment totals for those customers
    SELECT
        p.customer_id,
        strftime('%Y-%m', p.payment_date) AS month,   -- YYYY-MM format
        SUM(p.amount) AS monthly_amount
    FROM payment p
    JOIN top_customers tc ON tc.customer_id = p.customer_id
    GROUP BY p.customer_id, month
),
differences AS (                 -- 3. month-over-month absolute differences
    SELECT
        customer_id,
        month,
        ABS(monthly_amount 
            - LEAD(monthly_amount) OVER (PARTITION BY customer_id ORDER BY month)
        ) AS diff
    FROM monthly_totals
)
SELECT                            -- 4. largest MoM change among the top customers
    customer_id,
    month AS change_month,
    ROUND(diff, 2) AS difference
FROM differences
WHERE diff IS NOT NULL
ORDER BY diff DESC
LIMIT 1;