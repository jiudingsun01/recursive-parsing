WITH
/* aggregate every customer’s orders down to a single record */
ORDERS_PER_CUST AS (
    SELECT
        o."CustomerID",
        COUNT(DISTINCT o."OrderID")                   AS "Order_Count",
        SUM(ol."Quantity" * ol."UnitPrice")           AS "Order_Value"
    FROM   "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERS"       o
    JOIN   "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERLINES"   ol
           ON ol."OrderID" = o."OrderID"
    GROUP  BY o."CustomerID"
),
/* aggregate every customer’s invoices down to a single record */
INVOICES_PER_CUST AS (
    SELECT
        i."CustomerID",
        COUNT(DISTINCT i."InvoiceID")                 AS "Invoice_Count",
        SUM(il."ExtendedPrice")                       AS "Invoice_Value"
    FROM   "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES"     i
    JOIN   "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICELINES" il
           ON il."InvoiceID" = i."InvoiceID"
    GROUP  BY i."CustomerID"
),
/* keep only customers whose counts and total values match */
MATCHED_CUST AS (
    SELECT
        o."CustomerID"
    FROM   ORDERS_PER_CUST   o
    JOIN   INVOICES_PER_CUST i
           ON i."CustomerID" = o."CustomerID"
    WHERE  o."Order_Count"  = i."Invoice_Count"
       AND ROUND(o."Order_Value", 4) = ROUND(i."Invoice_Value", 4)
)
SELECT COUNT(*) AS "Customers_Matched"
FROM   MATCHED_CUST;