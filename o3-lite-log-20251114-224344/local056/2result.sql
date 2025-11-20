WITH monthly_totals AS (
    -- total amount each customer paid per calendar month
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS yr_mon,
        SUM(amount)                       AS month_total
    FROM payment
    GROUP BY customer_id, yr_mon
),
monthly_diffs AS (
    -- absolute change from previous month for every customer
    SELECT
        customer_id,
        ABS(month_total - LAG(month_total) OVER (
            PARTITION BY customer_id
            ORDER BY yr_mon
        )) AS diff
    FROM monthly_totals
),
avg_monthly_change AS (
    -- average of the month-to-month changes for every customer
    SELECT
        customer_id,
        AVG(diff) AS avg_change
    FROM monthly_diffs
    GROUP BY customer_id
)
SELECT
    c.first_name || ' ' || c.last_name AS full_name
FROM customer AS c
JOIN avg_monthly_change AS a
  ON c.customer_id = a.customer_id
ORDER BY a.avg_change DESC
LIMIT 1;