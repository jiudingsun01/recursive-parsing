WITH "INVOICE_TOTALS" AS (
    -- Calculate total value per invoice (sum of UnitPrice * Quantity across all its lines)
    SELECT
        "InvoiceID",
        SUM("UnitPrice" * "Quantity") AS "TOTAL_VALUE"
    FROM "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICELINES"
    GROUP BY "InvoiceID"
),
"INVOICE_QUARTER" AS (
    -- Attach quarter information (Q1–Q4) for invoices from the year 2013
    SELECT
        it."InvoiceID",
        it."TOTAL_VALUE",
        QUARTER(TO_DATE(inv."InvoiceDate")) AS "QUARTER_NO"
    FROM "INVOICE_TOTALS" it
    JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES" inv
          ON inv."InvoiceID" = it."InvoiceID"
    WHERE YEAR(TO_DATE(inv."InvoiceDate")) = 2013
),
"QUARTER_AVG" AS (
    -- Average invoice value per quarter
    SELECT
        "QUARTER_NO",
        AVG("TOTAL_VALUE") AS "AVG_VALUE"
    FROM "INVOICE_QUARTER"
    GROUP BY "QUARTER_NO"
)
-- Difference between the maximum and minimum quarterly averages
SELECT 
    ROUND(MAX("AVG_VALUE") - MIN("AVG_VALUE"), 4) AS "DIFFERENCE_MAX_MIN_AVG_INVOICE_VALUES"
FROM "QUARTER_AVG";