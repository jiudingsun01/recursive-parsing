WITH invoice_totals AS (
    /* 1.  Calculate the total value for each invoice in 2013 */
    SELECT 
        inv."InvoiceID",
        QUARTER(TO_DATE(inv."InvoiceDate"))         AS "Quarter",
        SUM(il."UnitPrice" * il."Quantity")         AS "InvoiceTotal"
    FROM 
        WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"       AS inv
    JOIN 
        WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"   AS il
      ON inv."InvoiceID" = il."InvoiceID"
    WHERE 
        YEAR(TO_DATE(inv."InvoiceDate")) = 2013
    GROUP BY 
        inv."InvoiceID",
        QUARTER(TO_DATE(inv."InvoiceDate"))
),
quarter_averages AS (
    /* 2.  Average invoice value per quarter */
    SELECT
        "Quarter",
        AVG("InvoiceTotal") AS "AvgInvoiceValue"
    FROM 
        invoice_totals
    GROUP BY 
        "Quarter"
)
/* 3.  Difference between the maximum and minimum quarterly averages */
SELECT 
    MAX("AvgInvoiceValue") - MIN("AvgInvoiceValue") AS "Difference_Max_Min_Avg_Invoice"
FROM 
    quarter_averages;