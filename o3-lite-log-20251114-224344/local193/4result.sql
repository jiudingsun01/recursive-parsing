WITH first_payment AS (          -- 1. first purchase moment for every customer
    SELECT
        customer_id,
        MIN(payment_date) AS first_payment_date
    FROM payment
    GROUP BY customer_id
),
customer_stats AS (              -- 2. LTV and its 7- & 30-day parts per customer
    SELECT
        p.customer_id,
        SUM(p.amount) AS total_ltv,
        SUM(
            CASE
                -- seconds between payment and first purchase <= 7 days
                WHEN (julianday(p.payment_date) - julianday(fp.first_payment_date))*86400 <= 7*86400
                THEN p.amount ELSE 0 END
        ) AS ltv_7,
        SUM(
            CASE
                -- seconds between payment and first purchase <= 30 days
                WHEN (julianday(p.payment_date) - julianday(fp.first_payment_date))*86400 <= 30*86400
                THEN p.amount ELSE 0 END
        ) AS ltv_30
    FROM payment AS p
    JOIN first_payment AS fp
      ON p.customer_id = fp.customer_id
    GROUP BY p.customer_id
    HAVING SUM(p.amount) > 0      -- exclude zero-LTV customers
),
per_customer AS (                 -- 3. % of LTV captured in 7 & 30 days
    SELECT
        total_ltv,
        100.0 * ltv_7  / total_ltv AS pct_7,
        100.0 * ltv_30 / total_ltv AS pct_30
    FROM customer_stats
)
-- 4. overall averages
SELECT
    ROUND(AVG(pct_7),   4) AS avg_pct_7_days,
    ROUND(AVG(pct_30),  4) AS avg_pct_30_days,
    ROUND(AVG(total_ltv),4) AS avg_total_ltv
FROM per_customer;