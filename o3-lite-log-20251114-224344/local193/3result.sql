WITH initial AS (
    /* 1.  First purchase (initial payment) and total lifetime sales (LTV) for every customer
          – keep only customers whose LTV > 0                                          */
    SELECT
        customer_id,
        MIN(payment_date) AS first_payment_date,
        SUM(amount)      AS total_ltv
    FROM payment
    GROUP BY customer_id
    HAVING SUM(amount) > 0
),
period_sales AS (
    /* 2.  Sales that fall within 7-day and 30-day exact windows from the first purchase */
    SELECT
        p.customer_id,
        SUM(CASE
                WHEN (julianday(p.payment_date) - julianday(i.first_payment_date)) <= 7
                THEN p.amount ELSE 0 END)  AS sales_7,
        SUM(CASE
                WHEN (julianday(p.payment_date) - julianday(i.first_payment_date)) <= 30
                THEN p.amount ELSE 0 END)  AS sales_30,
        i.total_ltv
    FROM payment AS p
    JOIN initial AS i
      ON p.customer_id = i.customer_id
    GROUP BY p.customer_id
),
ratios AS (
    /* 3.  Percentage of LTV captured in the first 7 and 30 days for every customer */
    SELECT
        customer_id,
        (sales_7  * 100.0) / total_ltv AS percent_7,
        (sales_30 * 100.0) / total_ltv AS percent_30,
        total_ltv
    FROM period_sales
)
SELECT
    ROUND(AVG(percent_7), 4)   AS avg_percent_first_7_days,
    ROUND(AVG(percent_30), 4)  AS avg_percent_first_30_days,
    ROUND(AVG(total_ltv), 4)   AS avg_total_lifetime_sales
FROM ratios;