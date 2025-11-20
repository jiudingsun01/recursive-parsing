WITH invoice_totals AS (
    -- Calculate each 2013 invoice’s total value and determine its quarter
    SELECT
        inv."InvoiceID",
        EXTRACT(QUARTER FROM TO_DATE(inv."InvoiceDate"))                AS quarter,
        SUM(lines."UnitPrice" * lines."Quantity")                       AS invoice_value
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"     AS inv
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES" AS lines
          ON inv."InvoiceID" = lines."InvoiceID"
    WHERE EXTRACT(YEAR FROM TO_DATE(inv."InvoiceDate")) = 2013
    GROUP BY
        inv."InvoiceID",
        EXTRACT(QUARTER FROM TO_DATE(inv."InvoiceDate"))
),
quarter_avgs AS (
    -- Compute the average invoice value for each quarter
    SELECT
        quarter,
        AVG(invoice_value) AS avg_invoice_value
    FROM invoice_totals
    GROUP BY quarter
)
-- Compute the difference between the max and min quarterly average invoice values
SELECT
    MAX(avg_invoice_value) - MIN(avg_invoice_value) AS max_min_avg_difference
FROM quarter_avgs;