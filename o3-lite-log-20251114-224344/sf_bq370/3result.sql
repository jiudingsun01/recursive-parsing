WITH order_totals AS (
    SELECT 
        o."CustomerID"                                AS customer_id,
        COUNT(DISTINCT o."OrderID")                   AS order_cnt,
        ROUND(SUM(ol."Quantity" * ol."UnitPrice" 
                  * (1 + ol."TaxRate" / 100)), 2)     AS order_value
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"        o
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"    ol
         ON o."OrderID" = ol."OrderID"
    GROUP BY o."CustomerID"
), invoice_totals AS (
    SELECT 
        i."CustomerID"               AS customer_id,
        COUNT(DISTINCT i."InvoiceID") AS invoice_cnt,
        ROUND(SUM(il."ExtendedPrice"), 2) AS invoice_value
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      i
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  il
         ON i."InvoiceID" = il."InvoiceID"
    GROUP BY i."CustomerID"
), matched_customers AS (
    SELECT 
        o.customer_id
    FROM order_totals   o
    JOIN invoice_totals i
      ON o.customer_id = i.customer_id
    WHERE o.order_cnt      = i.invoice_cnt
      AND o.order_value    = i.invoice_value
)
SELECT COUNT(*) AS "NumberOfCustomers"
FROM   matched_customers;