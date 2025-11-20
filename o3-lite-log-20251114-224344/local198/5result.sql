WITH customer_countries AS (
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(*) > 4
),
country_sales AS (
    SELECT BillingCountry AS Country,
           SUM(Total) AS total_sales
    FROM invoices
    WHERE BillingCountry IN (SELECT Country FROM customer_countries)
    GROUP BY BillingCountry
),
ordered_sales AS (
    SELECT total_sales,
           ROW_NUMBER() OVER (ORDER BY total_sales) AS rn,
           COUNT(*)  OVER () AS cnt
    FROM country_sales
)
SELECT AVG(total_sales) AS median_total_sales
FROM ordered_sales
WHERE rn = (cnt + 1) / 2
   OR rn = (cnt + 2) / 2;