WITH customer_list AS (
    SELECT "CustomerID"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_CUSTOMERS
), 
spend_2014 AS (
    SELECT inv."CustomerID",
           SUM(line."ExtendedPrice") AS total_spend_2014
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES line
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES inv
      ON line."InvoiceID" = inv."InvoiceID"
    WHERE inv."InvoiceDate" >= '2014-01-01'
      AND inv."InvoiceDate" <  '2015-01-01'
    GROUP BY inv."CustomerID"
), 
avg_monthly AS (
    SELECT cl."CustomerID",
           COALESCE(s.total_spend_2014, 0) / 12 AS avg_monthly_spend
    FROM customer_list cl
    LEFT JOIN spend_2014 s
           ON cl."CustomerID" = s."CustomerID"
)
SELECT MEDIAN(avg_monthly_spend) AS median_average_monthly_spending
FROM   avg_monthly;