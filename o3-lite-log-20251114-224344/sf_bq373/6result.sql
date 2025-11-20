SELECT 
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY "avg_monthly_spend") 
        AS "median_average_monthly_spending"
FROM (
    SELECT 
        i."CustomerID",
        SUM(il."ExtendedPrice") / 12.0 AS "avg_monthly_spend"
    FROM "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICELINES"  il
    JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES"      i
      ON il."InvoiceID" = i."InvoiceID"
    WHERE EXTRACT(YEAR FROM TO_DATE(i."InvoiceDate")) = 2014
    GROUP BY i."CustomerID"
) sub;