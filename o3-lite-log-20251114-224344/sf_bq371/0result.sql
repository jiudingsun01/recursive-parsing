WITH invoice_totals AS (
    /* 1. Calculate each invoice's total value (sum of UnitPrice * Quantity) */
    SELECT
        inv."InvoiceID",
        TO_DATE(inv."InvoiceDate") AS "InvoiceDate",
        SUM(il."UnitPrice" * il."Quantity") AS "InvoiceTotal"
    FROM
        WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES   inv
        JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES il
              ON inv."InvoiceID" = il."InvoiceID"
    WHERE
        DATE_PART('YEAR', TO_DATE(inv."InvoiceDate")) = 2013
    GROUP BY
        inv."InvoiceID",
        TO_DATE(inv."InvoiceDate")
),
quarter_averages AS (
    /* 2. Find average invoice value per quarter */
    SELECT
        DATE_PART('QUARTER', "InvoiceDate") AS "Quarter",
        AVG("InvoiceTotal")                 AS "AvgInvoiceValue"
    FROM
        invoice_totals
    GROUP BY
        DATE_PART('QUARTER', "InvoiceDate")
)
SELECT
    /* 3. Difference between maximum and minimum average invoice values */
    MAX("AvgInvoiceValue") - MIN("AvgInvoiceValue") AS "Difference_Max_Min_Avg"
FROM
    quarter_averages;