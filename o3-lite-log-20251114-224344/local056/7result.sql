WITH monthly_totals AS (
    -- total amount each customer paid every month (YYYY-MM)
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date)     AS year_month,
        SUM(amount)                         AS month_total
    FROM payment
    GROUP BY customer_id, year_month
),
monthly_changes AS (
    -- month-over-month change in the customer’s payment totals
    SELECT
        customer_id,
        ABS(month_total - LAG(month_total) OVER (
                PARTITION BY customer_id
                ORDER BY year_month
        ))                                   AS month_change
    FROM monthly_totals
),
avg_change_per_customer AS (
    -- average of the month-over-month changes (exclude first month where change is NULL)
    SELECT
        customer_id,
        AVG(month_change) AS avg_monthly_change
    FROM monthly_changes
    WHERE month_change IS NOT NULL
    GROUP BY customer_id
)
SELECT
    c.first_name || ' ' || c.last_name AS full_name
FROM avg_change_per_customer ac
JOIN customer c
  ON c.customer_id = ac.customer_id
ORDER BY ac.avg_monthly_change DESC
LIMIT 1;