WITH first_purchase AS (
    -- 1. first (earliest) purchase time for every customer
    SELECT 
        customer_id,
        MIN(payment_date) AS first_date
    FROM payment
    GROUP BY customer_id
),
payments_enriched AS (
    -- 2. attach the first purchase time to every payment row
    SELECT
        p.customer_id,
        p.amount,
        p.payment_date,
        fp.first_date
    FROM payment AS p
    JOIN first_purchase AS fp
      ON p.customer_id = fp.customer_id
),
per_customer AS (
    -- 3. lifetime sales and sales in first 7- & 30-day (exact-time) windows
    SELECT
        customer_id,
        SUM(amount) AS lifetime_sales,
        SUM(CASE 
                WHEN (julianday(payment_date) - julianday(first_date)) <= 7    -- 7×24 h
                THEN amount ELSE 0 END) AS sales_7d,
        SUM(CASE 
                WHEN (julianday(payment_date) - julianday(first_date)) <= 30   -- 30×24 h
                THEN amount ELSE 0 END) AS sales_30d
    FROM payments_enriched
    GROUP BY customer_id
),
percents AS (
    -- 4. compute percentages, keep only customers with positive lifetime sales
    SELECT
        customer_id,
        lifetime_sales,
        (sales_7d  * 100.0) / lifetime_sales AS pct_7d,
        (sales_30d * 100.0) / lifetime_sales AS pct_30d
    FROM per_customer
    WHERE lifetime_sales > 0
)
-- 5. overall averages
SELECT
    ROUND(AVG(pct_7d),   4) AS avg_pct_7d,
    ROUND(AVG(pct_30d),  4) AS avg_pct_30d,
    ROUND(AVG(lifetime_sales), 4) AS avg_ltv
FROM percents;