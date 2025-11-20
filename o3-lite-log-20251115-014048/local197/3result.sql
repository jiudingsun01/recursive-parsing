WITH top10 AS (
    -- 1. Identify the 10 customers who paid the most in total
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
monthly_totals AS (
    -- 2. Calculate each of those customers’ total payments per month (YYYY-MM)
    SELECT 
        customer_id,
        strftime('%Y-%m', payment_date) AS ym,
        SUM(amount) AS monthly_total
    FROM payment
    WHERE customer_id IN (SELECT customer_id FROM top10)
    GROUP BY customer_id, ym
),
mo_changes AS (
    -- 3. Compute month-over-month absolute change for each customer
    SELECT
        customer_id,
        ym,
        ABS(monthly_total 
            - LAG(monthly_total) OVER (PARTITION BY customer_id ORDER BY ym)
        ) AS diff
    FROM monthly_totals
)
-- 4. Pick the largest change and show customer, month (current month of the change) and the difference
SELECT 
    customer_id,
    ym  AS month,
    ROUND(diff, 2) AS difference
FROM mo_changes
WHERE diff IS NOT NULL
ORDER BY diff DESC
LIMIT 1;