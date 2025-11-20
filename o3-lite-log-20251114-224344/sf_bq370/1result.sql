WITH order_data AS (
    SELECT
        o."CustomerID",
        COUNT(DISTINCT o."OrderID") AS order_count,
        SUM(ol."Quantity" * ol."UnitPrice") AS order_total
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"        o
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"    ol
          ON o."OrderID" = ol."OrderID"
    GROUP BY o."CustomerID"
),
invoice_data AS (
    SELECT
        i."CustomerID",
        COUNT(DISTINCT i."InvoiceID") AS invoice_count,
        SUM(il."ExtendedPrice") AS invoice_total
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      i
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  il
          ON i."InvoiceID" = il."InvoiceID"
    GROUP BY i."CustomerID"
),
combined AS (
    SELECT
        od."CustomerID",
        od.order_count,
        id.invoice_count,
        od.order_total,
        id.invoice_total
    FROM order_data  od
    JOIN invoice_data id
          ON od."CustomerID" = id."CustomerID"
)
SELECT COUNT(*) AS "NUMBER_OF_MATCHING_CUSTOMERS"
FROM combined
WHERE order_count  = invoice_count
  AND ABS(order_total - invoice_total) < 0.0001;