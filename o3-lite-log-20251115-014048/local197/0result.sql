WITH top_customers AS (
    /* 1. identify the 10 customers with the highest total payments */
    SELECT customer_id,
           SUM(amount) AS total_paid
    FROM payment
    GROUP BY customer_id
    ORDER BY total_paid DESC
    LIMIT 10
),
customer_monthly AS (
    /* 2. monthly payment totals for those top customers */
    SELECT
        p.customer_id,
        strftime('%Y-%m', p.payment_date) AS month,
        SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN top_customers AS tc
      ON p.customer_id = tc.customer_id
    GROUP BY p.customer_id,
             strftime('%Y-%m', p.payment_date)
),
month_diffs AS (
    /* 3. month-over-month absolute differences */
    SELECT
        customer_id,
        month,                                           -- current (later) month
        ABS(month_total - LAG(month_total) OVER (
                PARTITION BY customer_id
                ORDER BY month
        )) AS diff
    FROM customer_monthly
)
SELECT
    customer_id,
    month,
    ROUND(diff, 2) AS difference
FROM month_diffs
WHERE diff IS NOT NULL
ORDER BY diff DESC
LIMIT 1;