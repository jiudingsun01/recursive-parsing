WITH invoice_values AS (
    /* 1.  Calculate total value of each invoice (sum of UnitPrice * Quantity) for invoices dated in 2013 */
    SELECT  i."InvoiceID",
            SUM(l."UnitPrice" * l."Quantity")   AS "InvoiceValue",
            TO_DATE(i."InvoiceDate")            AS "InvoiceDate"
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      i
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  l
           ON i."InvoiceID" = l."InvoiceID"
    WHERE   YEAR(TO_DATE(i."InvoiceDate")) = 2013
    GROUP BY
            i."InvoiceID",
            TO_DATE(i."InvoiceDate")
),
quarterly_averages AS (
    /* 2.  Compute average invoice value per quarter */
    SELECT  DATE_PART('quarter', "InvoiceDate")          AS "Quarter",
            AVG("InvoiceValue")                          AS "AvgInvoiceValue"
    FROM    invoice_values
    GROUP BY
            DATE_PART('quarter', "InvoiceDate")
)
-- 3.  Return the difference between the maximum and minimum average invoice values across quarters
SELECT  MAX("AvgInvoiceValue") - MIN("AvgInvoiceValue") AS "Difference_Max_Min_Avg_Invoice_Value_2013"
FROM    quarterly_averages;