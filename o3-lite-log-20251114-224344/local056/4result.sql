WITH monthly_totals AS (
    -- 1.  Sum payments per customer per month
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS ym,
        SUM(amount) AS monthly_total
    FROM payment
    GROUP BY customer_id, ym
),
monthly_diffs AS (
    -- 2.  Difference between consecutive months for each customer
    SELECT
        customer_id,
        ABS(monthly_total - LAG(monthly_total) OVER (PARTITION BY customer_id ORDER BY ym)) AS diff
    FROM monthly_totals
),
avg_changes AS (
    -- 3.  Average of those monthly differences
    SELECT
        customer_id,
        AVG(diff) AS avg_monthly_change
    FROM monthly_diffs
    WHERE diff IS NOT NULL          -- need at least two months to have a change
    GROUP BY customer_id
),
top_customer AS (
    -- 4.  Customer with the highest average monthly change
    SELECT customer_id
    FROM avg_changes
    ORDER BY avg_monthly_change DESC
    LIMIT 1
)
-- 5.  Return full name of that customer
SELECT
    c.first_name || ' ' || c.last_name AS full_name
FROM customer c
JOIN top_customer t ON c.customer_id = t.customer_id;