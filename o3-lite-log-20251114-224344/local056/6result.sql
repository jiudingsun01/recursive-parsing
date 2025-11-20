WITH monthly_totals AS (
    -- total payments of each customer per month (YYYY-MM)
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS yyyymm,
        SUM(amount) AS month_total
    FROM payment
    GROUP BY customer_id, yyyymm
),
month_diffs AS (
    -- month-to-month changes per customer
    SELECT
        customer_id,
        month_total 
            - LAG(month_total) OVER (PARTITION BY customer_id ORDER BY yyyymm) AS diff
    FROM monthly_totals
),
avg_changes AS (
    -- average absolute monthly change per customer
    SELECT
        customer_id,
        AVG(ABS(diff)) AS avg_monthly_change
    FROM month_diffs
    WHERE diff IS NOT NULL          -- need at least two months to have a change
    GROUP BY customer_id
),
top_customer AS (
    -- customer with the highest average monthly change
    SELECT customer_id
    FROM avg_changes
    ORDER BY avg_monthly_change DESC
    LIMIT 1
)
SELECT c.first_name || ' ' || c.last_name AS full_name
FROM customer c
JOIN top_customer tc ON c.customer_id = tc.customer_id;