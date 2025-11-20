WITH invoice_2014 AS (
    SELECT 
        i."CustomerID",
        TO_DATE(i."InvoiceDate")           AS invoice_date,
        l."ExtendedPrice"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES       i
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES   l
          ON i."InvoiceID" = l."InvoiceID"
    WHERE TO_DATE(i."InvoiceDate") BETWEEN '2014-01-01' AND '2014-12-31'
),
customer_yearly_totals AS (
    SELECT
        "CustomerID",
        SUM("ExtendedPrice") AS total_amount_2014
    FROM invoice_2014
    GROUP BY "CustomerID"
),
customer_avg_monthly AS (
    SELECT
        "CustomerID",
        total_amount_2014 / 12.0 AS avg_monthly_spend
    FROM customer_yearly_totals
)
SELECT 
    MEDIAN(avg_monthly_spend) AS median_average_monthly_spend
FROM customer_avg_monthly;