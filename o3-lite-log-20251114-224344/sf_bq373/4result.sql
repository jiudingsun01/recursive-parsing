-- Median of customers' average monthly spending in 2014
SELECT 
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY "avg_monthly_spend") 
        AS "median_avg_monthly_spend_2014"
FROM (
    /*  Average monthly spend per customer for 2014  */
    SELECT  
        inv."CustomerID",
        SUM(il."ExtendedPrice") / 12 AS "avg_monthly_spend"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES  il
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES      inv
      ON il."InvoiceID" = inv."InvoiceID"
    WHERE TO_DATE(inv."InvoiceDate") >= '2014-01-01'
      AND TO_DATE(inv."InvoiceDate") <  '2015-01-01'
    GROUP BY inv."CustomerID"
) AS customer_avg;