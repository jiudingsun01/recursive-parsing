WITH customer_first AS (
    -- 1.  First payment timestamp for every customer
    SELECT
        customer_id,
        MIN(payment_date) AS first_purchase
    FROM payment
    GROUP BY customer_id
),
customer_ltv AS (
    -- 2.  Lifetime value and the value captured inside 7- & 30-day windows
    SELECT
        p.customer_id,
        SUM(p.amount)                                                       AS ltv_total,
        SUM(CASE                                    -- first 7×24 hours
                WHEN p.payment_date <= datetime(cf.first_purchase,'+168 hours')
                THEN p.amount ELSE 0 END)                                   AS ltv_7d,
        SUM(CASE                                    -- first 30×24 hours
                WHEN p.payment_date <= datetime(cf.first_purchase,'+720 hours')
                THEN p.amount ELSE 0 END)                                   AS ltv_30d
    FROM payment AS p
    JOIN customer_first AS cf
      ON p.customer_id = cf.customer_id
    GROUP BY p.customer_id
),
customer_pct AS (
    -- 3.  Percentages of lifetime sales inside each window, keep only customers with sales
    SELECT
        customer_id,
        ltv_total,
        ltv_7d,
        ltv_30d,
        ltv_7d  * 1.0 / ltv_total AS pct_7d,
        ltv_30d * 1.0 / ltv_total AS pct_30d
    FROM customer_ltv
    WHERE ltv_total > 0                    -- exclude zero-LTV customers
)
-- 4.  Averages requested
SELECT
    ROUND(AVG(pct_7d) ,4)  AS avg_pct_7d,
    ROUND(AVG(pct_30d),4)  AS avg_pct_30d,
    ROUND(AVG(ltv_total),4) AS avg_ltv_total
FROM customer_pct;