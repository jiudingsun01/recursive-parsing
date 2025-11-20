WITH monthly_totals AS (          -- 1. total payments each month per customer
    SELECT 
        customer_id,
        strftime('%Y-%m', payment_date) AS yr_mo,
        SUM(amount)                    AS month_total
    FROM payment
    GROUP BY customer_id, yr_mo
),

month_diffs AS (                  -- 2. month-to-month changes per customer
    SELECT
        customer_id,
        ABS(month_total - LAG(month_total) OVER (
            PARTITION BY customer_id 
            ORDER BY yr_mo)
        ) AS diff
    FROM monthly_totals
),

avg_month_change AS (             -- 3. average of those changes per customer
    SELECT
        customer_id,
        AVG(diff) AS avg_change
    FROM month_diffs
    WHERE diff IS NOT NULL        -- need at least two months to have a change
    GROUP BY customer_id
)

SELECT 
    c.first_name || ' ' || c.last_name AS full_name
FROM avg_month_change amc
JOIN customer c
  ON c.customer_id = amc.customer_id
ORDER BY amc.avg_change DESC       -- 4. highest average monthly change
LIMIT 1;