WITH first_purchase AS (          -- 1) first payment (purchase) moment for every customer
    SELECT
        customer_id,
        MIN(payment_date) AS first_purchase
    FROM payment
    GROUP BY customer_id
),
customer_sales AS (               -- 2) lifetime sales and sales inside 7- and 30-day windows
    SELECT
        p.customer_id,
        SUM(p.amount)                                                   AS total_ltv,
        SUM(
            CASE
                WHEN p.payment_date <= DATETIME(fp.first_purchase,'+7 days')
                THEN p.amount ELSE 0
            END)                                                        AS ltv_7,
        SUM(
            CASE
                WHEN p.payment_date <= DATETIME(fp.first_purchase,'+30 days')
                THEN p.amount ELSE 0
            END)                                                        AS ltv_30
    FROM payment p
    JOIN first_purchase fp
      ON p.customer_id = fp.customer_id
    GROUP BY p.customer_id
),
customer_pct AS (                 -- 3) percentage of LTV captured in 7 / 30 days
    SELECT
        customer_id,
        total_ltv,
        (ltv_7  * 100.0) / total_ltv  AS pct_7,
        (ltv_30 * 100.0) / total_ltv  AS pct_30
    FROM customer_sales
    WHERE total_ltv > 0            -- exclude customers with zero LTV
)
SELECT
    ROUND(AVG(pct_7 ),4) AS avg_pct_7day,
    ROUND(AVG(pct_30),4) AS avg_pct_30day,
    ROUND(AVG(total_ltv),4) AS avg_total_ltv
FROM customer_pct;