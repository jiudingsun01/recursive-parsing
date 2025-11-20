WITH
/*--- 1. Aggregate every order line per customer & stock item ---*/
ORDER_ITEMS AS (
    SELECT
        o."CustomerID",
        ol."StockItemID",
        SUM(ol."Quantity")                       AS ORDER_QTY,
        SUM(ol."Quantity" * ol."UnitPrice")      AS ORDER_VAL
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"        o
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"    ol
      ON ol."OrderID" = o."OrderID"
    GROUP BY
        o."CustomerID",
        ol."StockItemID"
),

/*--- 2. Aggregate every invoice line per customer & stock item ---*/
INVOICE_ITEMS AS (
    SELECT
        i."CustomerID",
        il."StockItemID",
        SUM(il."Quantity")                       AS INVOICE_QTY,
        SUM(il."Quantity" * il."UnitPrice")      AS INVOICE_VAL
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      i
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  il
      ON il."InvoiceID" = i."InvoiceID"
    GROUP BY
        i."CustomerID",
        il."StockItemID"
),

/*--- 3. Detail-level differences (FULL OUTER JOIN to catch mismatches) ---*/
ITEM_DIFF AS (
    SELECT
        COALESCE(oi."CustomerID", ii."CustomerID")   AS "CustomerID",
        COALESCE(oi."StockItemID", ii."StockItemID") AS "StockItemID",
        COALESCE(oi.ORDER_QTY,0)  - COALESCE(ii.INVOICE_QTY,0)  AS QTY_DIFF,
        COALESCE(oi.ORDER_VAL,0)  - COALESCE(ii.INVOICE_VAL,0)  AS VAL_DIFF
    FROM ORDER_ITEMS  oi
    FULL OUTER JOIN INVOICE_ITEMS ii
      ON  oi."CustomerID" = ii."CustomerID"
      AND oi."StockItemID" = ii."StockItemID"
),

/*--- 4. Header-level (order vs invoice) aggregates per customer ---*/
ORDER_HDR AS (
    SELECT
        o."CustomerID",
        COUNT(DISTINCT o."OrderID")                     AS ORDER_CNT,
        SUM(ol."Quantity" * ol."UnitPrice")            AS ORDER_VAL
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"       o
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"   ol
      ON ol."OrderID" = o."OrderID"
    GROUP BY o."CustomerID"
),
INVOICE_HDR AS (
    SELECT
        i."CustomerID",
        COUNT(DISTINCT i."InvoiceID")                  AS INVOICE_CNT,
        SUM(il."Quantity" * il."UnitPrice")           AS INVOICE_VAL
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"     i
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES" il
      ON il."InvoiceID" = i."InvoiceID"
    GROUP BY i."CustomerID"
),

/*--- 5. Customers whose header-level aggregates match exactly ---*/
HDR_MATCH AS (
    SELECT
        o."CustomerID"
    FROM ORDER_HDR  o
    JOIN INVOICE_HDR i
      ON o."CustomerID" = i."CustomerID"
    WHERE o.ORDER_CNT = i.INVOICE_CNT
      AND ABS(o.ORDER_VAL - i.INVOICE_VAL) < 0.0001          -- tolerance for floating arithmetic
)

/*--- 6. Final answer: customers whose line-level AND header-level match ---*/
SELECT COUNT(*) AS "MATCHING_CUSTOMER_COUNT"
FROM HDR_MATCH h
WHERE NOT EXISTS (
    SELECT 1
    FROM ITEM_DIFF d
    WHERE d."CustomerID" = h."CustomerID"
      AND (d.QTY_DIFF <> 0 OR ABS(d.VAL_DIFF) > 0.0001)
);