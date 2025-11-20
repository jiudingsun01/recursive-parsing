WITH invoice_totals AS ( 
    SELECT 
        inv."InvoiceID",
        DATE_PART('quarter', TO_DATE(inv."InvoiceDate"))     AS quarter,
        SUM(line."UnitPrice" * line."Quantity")              AS invoice_total
    FROM "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES"      AS inv
    JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICELINES"  AS line
          ON inv."InvoiceID" = line."InvoiceID"
    WHERE DATE_PART('year', TO_DATE(inv."InvoiceDate")) = 2013
    GROUP BY 
        inv."InvoiceID",
        DATE_PART('quarter', TO_DATE(inv."InvoiceDate"))
), quarter_avgs AS ( 
    SELECT 
        quarter,
        AVG(invoice_total) AS avg_invoice_value
    FROM invoice_totals
    GROUP BY quarter
)
SELECT 
    MAX(avg_invoice_value) - MIN(avg_invoice_value) AS difference_between_max_and_min_avg_invoice_values
FROM quarter_avgs;