WITH monthly AS (
    /* 1.  Monthly payment totals for every customer */
    SELECT 
        customer_id,
        strftime('%Y-%m', payment_date) AS month,
        SUM(amount)                    AS month_total
    FROM payment
    GROUP BY customer_id, month
),
top10 AS (
    /* 2.  Ten customers who paid the most overall */
    SELECT customer_id
    FROM payment
    GROUP BY customer_id
    ORDER BY SUM(amount) DESC
    LIMIT 10
),
top10_monthly AS (
    /* 3.  Keep only the month records that belong to those top customers */
    SELECT m.*
    FROM monthly m
    JOIN top10  t USING (customer_id)
),
mo_diff AS (
    /* 4.  Month-over-month differences for each of the top customers */
    SELECT
        customer_id,
        month,
        month_total,
        LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month)            AS prev_total,
        ABS(month_total - LAG(month_total) OVER (PARTITION BY customer_id ORDER BY month)) AS diff
    FROM top10_monthly
)
SELECT 
    d.customer_id,
    c.first_name,
    c.last_name,
    d.month,                       -- the later month of the two compared
    ROUND(d.diff, 2) AS difference -- largest MoM change, 2-decimal rounded
FROM mo_diff d
JOIN customer c ON c.customer_id = d.customer_id
WHERE d.diff IS NOT NULL
ORDER BY d.diff DESC
LIMIT 1;