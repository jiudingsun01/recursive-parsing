WITH first_purchase AS (
    -- 1. Earliest (initial) payment timestamp per customer
    SELECT 
        customer_id,
        MIN(payment_date) AS first_purchase_date
    FROM payment
    GROUP BY customer_id
),
customer_ltv AS (
    -- 2.  Total LTV, LTV in first 7-days and 30-days after first purchase
    SELECT
        p.customer_id,
        SUM(p.amount)                                                     AS total_ltv,
        SUM(CASE 
                WHEN p.payment_date <= datetime(fp.first_purchase_date, '+7 days')
                THEN p.amount ELSE 0 
            END)                                                         AS ltv_7_days,
        SUM(CASE 
                WHEN p.payment_date <= datetime(fp.first_purchase_date, '+30 days')
                THEN p.amount ELSE 0 
            END)                                                         AS ltv_30_days
    FROM payment AS p
    JOIN first_purchase AS fp
         ON p.customer_id = fp.customer_id
    GROUP BY p.customer_id
),
customer_pct AS (
    -- 3.  % of LTV captured in the first 7 and 30 days (exclude zero-LTV customers)
    SELECT
        customer_id,
        total_ltv,
        (ltv_7_days  * 100.0) / total_ltv       AS pct_7_days,
        (ltv_30_days * 100.0) / total_ltv       AS pct_30_days
    FROM customer_ltv
    WHERE total_ltv > 0
)
-- 4.  Averages across all qualifying customers
SELECT
    ROUND(AVG(pct_7_days),  4) AS avg_pct_ltv_7_days,
    ROUND(AVG(pct_30_days), 4) AS avg_pct_ltv_30_days,
    ROUND(AVG(total_ltv),   4) AS avg_total_ltv
FROM customer_pct;