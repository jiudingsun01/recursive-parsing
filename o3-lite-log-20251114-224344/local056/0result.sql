WITH monthly_totals AS (
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS year_month,
        SUM(amount) AS month_total
    FROM payment
    GROUP BY customer_id, year_month
),
monthly_changes AS (
    SELECT
        customer_id,
        ABS(month_total - LAG(month_total) OVER (
            PARTITION BY customer_id
            ORDER BY year_month
        )) AS change_amount
    FROM monthly_totals
),
average_changes AS (
    SELECT
        customer_id,
        AVG(change_amount) AS avg_monthly_change
    FROM monthly_changes
    WHERE change_amount IS NOT NULL          -- need at least two months
    GROUP BY customer_id
),
top_customer AS (
    SELECT customer_id
    FROM average_changes
    ORDER BY avg_monthly_change DESC
    LIMIT 1
)
SELECT
    c.first_name || ' ' || c.last_name AS full_name
FROM customer c
JOIN top_customer t
  ON c.customer_id = t.customer_id;