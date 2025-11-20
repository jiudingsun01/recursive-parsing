WITH top_customers AS (
    -- 1. Top-10 customers by total payments
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
), monthly_totals AS (
    -- 2. Monthly payment totals for those customers (YYYY-MM granularity)
    SELECT
        p.customer_id,
        strftime('%Y-%m', payment_date) AS month,
        SUM(p.amount)                    AS month_total
    FROM payment AS p
    JOIN top_customers AS t
      ON p.customer_id = t.customer_id
    GROUP BY p.customer_id, month
), month_diffs AS (
    -- 3. Month-over-month differences using window LAG
    SELECT
        customer_id,
        month,
        month_total,
        LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month) AS prev_month_total
    FROM monthly_totals
), changes AS (
    -- 4. Absolute differences (exclude the first month where no previous exists)
    SELECT
        customer_id,
        month,
        ROUND(ABS(month_total - prev_month_total), 2) AS diff
    FROM month_diffs
    WHERE prev_month_total IS NOT NULL
)
-- 5. Pick the maximum month-over-month change
SELECT
    customer_id,
    month,
    diff AS max_month_over_month_difference
FROM changes
ORDER BY diff DESC
LIMIT 1;