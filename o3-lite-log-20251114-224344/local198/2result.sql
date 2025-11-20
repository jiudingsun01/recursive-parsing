WITH eligible_countries AS (               -- countries with more than 4 customers
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(*) > 4
),
eligible_invoices AS (                     -- invoices billed to those countries
    SELECT  Total,
            ROW_NUMBER() OVER (ORDER BY Total)      AS rn,
            COUNT(*)     OVER ()                    AS cnt
    FROM invoices
    WHERE BillingCountry IN (SELECT Country FROM eligible_countries)
)
SELECT ROUND(AVG(Total),4) AS median_total          -- median of the totals
FROM   eligible_invoices
WHERE  rn = (cnt + 1) / 2 
   OR  rn = (cnt + 2) / 2;