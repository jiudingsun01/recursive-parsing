WITH invoice_totals AS (
    -- Calculate total value (UnitPrice * Quantity) for each invoice
    SELECT
        il."InvoiceID",
        SUM(il."UnitPrice" * il."Quantity") AS "invoice_total"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES" AS il
    GROUP BY il."InvoiceID"
),
invoice_2013 AS (
    -- Attach invoice dates and keep only those in 2013
    SELECT
        QUARTER(TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD'))                AS "quarter",
        it."invoice_total"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      AS inv
    JOIN invoice_totals                                                   AS it
          ON inv."InvoiceID" = it."InvoiceID"
    WHERE TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD') BETWEEN '2013-01-01' AND '2013-12-31'
),
quarter_averages AS (
    -- Average invoice value per quarter
    SELECT
        "quarter",
        AVG("invoice_total") AS "avg_invoice_value"
    FROM invoice_2013
    GROUP BY "quarter"
)
-- Difference between maximum and minimum average invoice values across quarters
SELECT 
    ROUND(MAX("avg_invoice_value") - MIN("avg_invoice_value"), 4) AS "difference_avg_invoice_value"
FROM quarter_averages;