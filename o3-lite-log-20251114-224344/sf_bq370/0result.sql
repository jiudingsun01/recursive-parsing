WITH order_stats AS (
    SELECT
        o."CustomerID",
        COUNT(DISTINCT o."OrderID")                                     AS order_count,
        SUM(ol."Quantity" * ol."UnitPrice")                             AS order_total
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_ORDERS        AS o
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_ORDERLINES    AS ol
          ON o."OrderID" = ol."OrderID"
    GROUP BY o."CustomerID"
),
invoice_stats AS (
    SELECT
        i."CustomerID",
        COUNT(DISTINCT i."InvoiceID")                                   AS invoice_count,
        SUM(il."Quantity" * il."UnitPrice")                             AS invoice_total
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES      AS i
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES  AS il
          ON i."InvoiceID" = il."InvoiceID"
    GROUP BY i."CustomerID"
),
matching_customers AS (
    SELECT 
        o."CustomerID"
    FROM order_stats  AS o
    JOIN invoice_stats AS i
          ON o."CustomerID" = i."CustomerID"
    WHERE o.order_count  = i.invoice_count
      AND o.order_total  = i.invoice_total
)
SELECT COUNT(*) AS matching_customer_count
FROM   matching_customers;