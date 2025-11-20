WITH "orders_agg" AS (
    SELECT 
        O."CustomerID",
        COUNT(DISTINCT O."OrderID")      AS "orders_count",
        SUM(OL."Quantity" * OL."UnitPrice") AS "orders_value"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"       O
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"   OL
      ON O."OrderID" = OL."OrderID"
    GROUP BY O."CustomerID"
),
"invoices_agg" AS (
    SELECT 
        I."CustomerID",
        COUNT(DISTINCT I."InvoiceID")      AS "invoices_count",
        SUM(IL."Quantity" * IL."UnitPrice") AS "invoices_value"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"     I
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES" IL
      ON I."InvoiceID" = IL."InvoiceID"
    GROUP BY I."CustomerID"
),
"matched_customers" AS (
    SELECT 
        o."CustomerID"
    FROM "orders_agg"  o
    JOIN "invoices_agg" i
      ON o."CustomerID" = i."CustomerID"
    WHERE o."orders_count" = i."invoices_count"
      AND ROUND(o."orders_value", 2) = ROUND(i."invoices_value", 2)
)
SELECT COUNT(*) AS "matching_customer_count"
FROM "matched_customers";