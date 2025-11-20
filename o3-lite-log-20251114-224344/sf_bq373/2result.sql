WITH invoice_lines_2014 AS (
    SELECT
        inv."CustomerID",
        DATE_TRUNC('month', TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD')) AS invoice_month,
        SUM(il."ExtendedPrice") AS month_total
    FROM
        WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"   inv
        JOIN
        WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES" il
          ON inv."InvoiceID" = il."InvoiceID"
    WHERE
        TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD') BETWEEN '2014-01-01' AND '2014-12-31'
    GROUP BY
        inv."CustomerID",
        invoice_month
),
customer_avg_monthly AS (
    SELECT
        "CustomerID",
        SUM(month_total) / 12 AS avg_monthly_spend
    FROM
        invoice_lines_2014
    GROUP BY
        "CustomerID"
)
SELECT
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY avg_monthly_spend) 
        AS median_avg_monthly_spending
FROM
    customer_avg_monthly;