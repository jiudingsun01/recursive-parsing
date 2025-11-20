WITH customer_totals AS (
    /* 1. Top-10 customers by total payments */
    SELECT customer_id,
           SUM(amount) AS total_amount
    FROM payment
    GROUP BY customer_id
    ORDER BY total_amount DESC
    LIMIT 10
),
monthly AS (
    /* 2. Monthly payment totals for those customers */
    SELECT p.customer_id,
           strftime('%Y-%m', p.payment_date) AS ym,          -- year-month
           SUM(p.amount) AS month_total
    FROM payment AS p
    JOIN customer_totals AS ct
      ON ct.customer_id = p.customer_id
    GROUP BY p.customer_id, ym
),
diffs AS (
    /* 3. Month-over-month differences */
    SELECT
        customer_id,
        LEAD(ym) OVER (PARTITION BY customer_id ORDER BY ym)          AS change_month,  -- later month
        ABS(LEAD(month_total) OVER (PARTITION BY customer_id ORDER BY ym)
            - month_total)                                            AS diff
    FROM monthly
)
SELECT
    customer_id,
    change_month AS month,
    ROUND(diff, 2) AS max_monthly_difference
FROM diffs
WHERE change_month IS NOT NULL
ORDER BY diff DESC
LIMIT 1;