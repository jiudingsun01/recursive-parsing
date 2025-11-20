WITH inv_totals AS (
    /* 1.  Calculate each invoice’s total value (Σ(UnitPrice * Quantity)) */
    SELECT 
        inv."InvoiceID",
        QUARTER(TO_DATE(inv."InvoiceDate"))              AS "Quarter",
        SUM(lines."UnitPrice" * lines."Quantity")        AS "InvoiceTotal"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES     AS inv
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES AS lines
          ON inv."InvoiceID" = lines."InvoiceID"
    WHERE EXTRACT(YEAR FROM TO_DATE(inv."InvoiceDate")) = 2013
    GROUP BY 
        inv."InvoiceID",
        QUARTER(TO_DATE(inv."InvoiceDate"))
),
quarter_avgs AS (
    /* 2.  Average invoice value per quarter */
    SELECT 
        "Quarter",
        AVG("InvoiceTotal") AS "AvgInvoiceValue"
    FROM inv_totals
    GROUP BY "Quarter"
)
/* 3.  Difference between the maximum and minimum average invoice values */
SELECT 
    MAX("AvgInvoiceValue") - MIN("AvgInvoiceValue") AS "Difference_Max_Min_Avg_Invoice"
FROM quarter_avgs;