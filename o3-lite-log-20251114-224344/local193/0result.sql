WITH first_purchase AS (
    SELECT 
        customer_id,
        MIN(payment_date) AS first_purchase_date
    FROM payment
    GROUP BY customer_id
),
customer_sales AS (
    SELECT
        p.customer_id,
        SUM(p.amount)                                                    AS lifetime_sales,
        SUM(CASE 
                WHEN (julianday(p.payment_date) - julianday(f.first_purchase_date)) <= 7 
                     THEN p.amount 
                ELSE 0 
            END)                                                        AS sales_7d,
        SUM(CASE 
                WHEN (julianday(p.payment_date) - julianday(f.first_purchase_date)) <= 30 
                     THEN p.amount 
                ELSE 0 
            END)                                                        AS sales_30d
    FROM payment p
    JOIN first_purchase f
      ON p.customer_id = f.customer_id
    GROUP BY p.customer_id
),
customer_percentages AS (
    SELECT
        customer_id,
        lifetime_sales,
        (sales_7d  * 100.0) / lifetime_sales AS pct_7d,
        (sales_30d * 100.0) / lifetime_sales AS pct_30d
    FROM customer_sales
    WHERE lifetime_sales > 0         -- exclude customers with zero lifetime value
)
SELECT
    ROUND(AVG(pct_7d), 4)  AS avg_pct_first_7_days,
    ROUND(AVG(pct_30d),4)  AS avg_pct_first_30_days,
    ROUND(AVG(lifetime_sales),4) AS avg_total_lifetime_sales
FROM customer_percentages;