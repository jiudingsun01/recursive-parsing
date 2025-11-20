WITH monthly_totals AS (
    -- 1.  Sum payments per customer for every calendar month
    SELECT
        customer_id,
        strftime('%Y-%m', payment_date) AS yr_mo,
        SUM(amount)                     AS month_total
    FROM payment
    GROUP BY customer_id, yr_mo
),
deltas AS (
    -- 2.  For each customer, find the change from the previous month
    SELECT
        customer_id,
        month_total
          - LAG(month_total) OVER (PARTITION BY customer_id ORDER BY yr_mo) AS month_change
    FROM monthly_totals
),
avg_change AS (
    -- 3.  Average the absolute monthly changes per customer
    SELECT
        customer_id,
        AVG(ABS(month_change)) AS avg_monthly_change
    FROM deltas
    WHERE month_change IS NOT NULL          -- need a previous month to compute change
    GROUP BY customer_id
),
top_customer AS (
    -- 4.  Pick the customer with the highest average monthly change
    SELECT customer_id
    FROM   avg_change
    ORDER  BY avg_monthly_change DESC
    LIMIT  1
)
-- 5.  Return that customer's full name
SELECT
    c.first_name || ' ' || c.last_name AS full_name
FROM customer AS c
JOIN top_customer AS t
  ON c.customer_id = t.customer_id;