WITH top_customers AS (                         -- 1. 10 biggest spenders overall
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
payments_monthly AS (                           -- 2. Monthly totals for those customers
    SELECT
        p.customer_id,
        strftime('%Y-%m', p.payment_date) AS ym,     -- month in YYYY-MM format
        SUM(p.amount)           AS month_total
    FROM payment AS p
    JOIN top_customers tc 
      ON p.customer_id = tc.customer_id
    GROUP BY p.customer_id, ym
),
payments_with_lag AS (                          -- 3. Add previous‐month total per customer
    SELECT
        pm.customer_id,
        pm.ym,
        pm.month_total,
        LAG(pm.month_total) OVER (PARTITION BY pm.customer_id ORDER BY pm.ym) AS prev_month_total
    FROM payments_monthly pm
),
diffs AS (                                      -- 4. Month-over-month absolute differences
    SELECT
        customer_id,
        ym,
        ABS(month_total - prev_month_total) AS diff
    FROM payments_with_lag
    WHERE prev_month_total IS NOT NULL
)
-- 5. Pick the greatest month-over-month change
SELECT 
    customer_id,
    ym  AS month,
    ROUND(diff, 2) AS difference
FROM diffs
ORDER BY diff DESC
LIMIT 1;