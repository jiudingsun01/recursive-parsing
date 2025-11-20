WITH top_customers AS (
    /* 1. Find the 10 customers who have paid the most in total */
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
monthly_totals AS (
    /* 2. Monthly (YYYY-MM) payment totals for those customers */
    SELECT
        p.customer_id,
        strftime('%Y-%m', p.payment_date) AS year_month,
        SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN top_customers tc
      ON p.customer_id = tc.customer_id
    GROUP BY
        p.customer_id,
        year_month
),
month_over_month AS (
    /* 3. Difference to the previous month for each customer */
    SELECT
        customer_id,
        year_month,
        month_total,
        LAG(month_total) OVER (
            PARTITION BY customer_id
            ORDER BY year_month
        ) AS prev_month_total
    FROM monthly_totals
),
diffs AS (
    /* 4. Keep only rows that have a previous month and compute absolute change */
    SELECT
        customer_id,
        year_month,
        ABS(month_total - prev_month_total) AS diff
    FROM month_over_month
    WHERE prev_month_total IS NOT NULL
)
-- 5. Pick the largest month-over-month change among the top 10 customers
SELECT
    customer_id,
    year_month,
    ROUND(diff, 2) AS max_monthly_difference
FROM diffs
ORDER BY diff DESC
LIMIT 1;