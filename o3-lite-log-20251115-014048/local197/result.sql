WITH total_per_customer AS (
    -- total amount each customer has paid
    SELECT customer_id,
           SUM(amount) AS total_amount
    FROM payment
    GROUP BY customer_id
),
top_customers AS (
    -- 10 customers who paid the most overall
    SELECT customer_id
    FROM total_per_customer
    ORDER BY total_amount DESC
    LIMIT 10
),
monthly_totals AS (
    -- monthly payment totals for those top customers
    SELECT
        p.customer_id,
        strftime('%Y-%m', p.payment_date) AS month,
        SUM(p.amount)                 AS month_total
    FROM payment AS p
    WHERE p.customer_id IN (SELECT customer_id FROM top_customers)
    GROUP BY p.customer_id, month
),
monthly_changes AS (
    -- month-over-month absolute change in payment totals
    SELECT
        customer_id,
        month,
        ROUND(ABS(month_total 
              - LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month)), 2) AS diff
    FROM monthly_totals
)
-- pick the greatest month-over-month change among the top customers
SELECT customer_id,
       month,
       diff
FROM   monthly_changes
WHERE  diff IS NOT NULL
ORDER  BY diff DESC
LIMIT 1;