WITH countries_with_many_customers AS (
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(CustomerId) > 4
),
filtered_invoices AS (
    SELECT Total
    FROM invoices
    WHERE BillingCountry IN (SELECT Country FROM countries_with_many_customers)
),
ordered_totals AS (
    SELECT
        Total,
        ROW_NUMBER() OVER (ORDER BY Total) AS rn,
        COUNT(*)  OVER ()               AS cnt
    FROM filtered_invoices
)
SELECT ROUND(AVG(Total), 4) AS median_total_sales
FROM ordered_totals
WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2);