WITH countries_customer AS (
    -- 1. Countries that have more than 4 customers
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(*) > 4
),
sales_country AS (
    -- 2. Total sales (invoice totals) per country
    SELECT BillingCountry AS Country,
           SUM(Total)      AS total_sales
    FROM invoices
    GROUP BY BillingCountry
),
filtered AS (
    -- 3. Keep only the countries that satisfy the customer condition
    SELECT total_sales
    FROM sales_country sc
    JOIN countries_customer cc
      ON cc.Country = sc.Country
),
ordered AS (
    -- 4. Order the totals and keep row numbers and overall count
    SELECT
        total_sales,
        ROW_NUMBER() OVER (ORDER BY total_sales)         AS rn,
        COUNT(*)     OVER ()                             AS cnt
    FROM filtered
)
-- 5. Pick the middle value(s) and compute the median
SELECT ROUND(AVG(total_sales), 4) AS median_total_sales
FROM ordered
WHERE rn IN ( CAST((cnt + 1) / 2 AS INTEGER),
              CAST((cnt + 2) / 2 AS INTEGER) );