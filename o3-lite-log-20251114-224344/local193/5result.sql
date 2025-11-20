WITH first_payment AS (
    /* 1. Find each customer's first (earliest) payment date */
    SELECT
        customer_id,
        MIN(payment_date) AS first_payment_date
    FROM payment
    GROUP BY customer_id
),
customer_ltv AS (
    /* 2. Compute lifetime‐to‐date (LTV) and the amounts collected
          in the first 7 and 30 days after the very first payment */
    SELECT
        p.customer_id,
        SUM(p.amount)                                                    AS ltv_total,
        SUM(CASE
                WHEN p.payment_date <= DATETIME(fp.first_payment_date,'+7 days')
                THEN p.amount ELSE 0 END)                               AS ltv_7d,
        SUM(CASE
                WHEN p.payment_date <= DATETIME(fp.first_payment_date,'+30 days')
                THEN p.amount ELSE 0 END)                               AS ltv_30d
    FROM payment AS p
    JOIN first_payment AS fp
      ON fp.customer_id = p.customer_id
    GROUP BY p.customer_id
),
ratios AS (
    /* 3. Turn 7-day & 30-day amounts into percentages of total LTV.
          Skip customers whose total LTV is zero. */
    SELECT
        customer_id,
        ltv_total,
        (ltv_7d  * 100.0) / ltv_total        AS pct_7d,
        (ltv_30d * 100.0) / ltv_total        AS pct_30d
    FROM customer_ltv
    WHERE ltv_total > 0
)
SELECT
    ROUND(AVG(pct_7d), 4)   AS avg_pct_ltv_7d,
    ROUND(AVG(pct_30d), 4)  AS avg_pct_ltv_30d,
    ROUND(AVG(ltv_total),4) AS avg_total_ltv
FROM ratios;