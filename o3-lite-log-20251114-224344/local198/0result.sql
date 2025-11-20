WITH countries_more_than_4 AS (
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(*) > 4
),
filtered_invoices AS (
    SELECT Total
    FROM invoices
    WHERE BillingCountry IN (SELECT Country FROM countries_more_than_4)
),
ordered_totals AS (
    SELECT
        Total,
        ROW_NUMBER() OVER (ORDER BY Total) AS rn,
        COUNT(*) OVER () AS cnt
    FROM filtered_invoices
)
SELECT ROUND(AVG(Total), 4) AS median_total
FROM ordered_totals
WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2);