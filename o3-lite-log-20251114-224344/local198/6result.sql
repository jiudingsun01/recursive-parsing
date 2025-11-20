WITH EligibleCountries AS (
    SELECT Country
    FROM customers
    GROUP BY Country
    HAVING COUNT(CustomerId) > 4
),
CountrySales AS (
    SELECT BillingCountry AS Country,
           SUM(Total) AS TotalSales
    FROM invoices
    WHERE BillingCountry IN (SELECT Country FROM EligibleCountries)
    GROUP BY BillingCountry
),
OrderedSales AS (
    SELECT TotalSales,
           ROW_NUMBER() OVER (ORDER BY TotalSales) AS rn,
           COUNT(*)  OVER ()                       AS cnt
    FROM CountrySales
)
SELECT ROUND(AVG(TotalSales), 4) AS median_total_sales
FROM OrderedSales
WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2);