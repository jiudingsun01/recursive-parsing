WITH
/* -------------------------------------------------- */
/* 1.  Bring order-lines together with their customer */
/* -------------------------------------------------- */
ORDER_LINES AS (
    SELECT
        so."CustomerID"                                       AS customer_id,
        so."OrderID"                                         AS order_id,
        ol."StockItemID"                                     AS stock_item_id,
        ol."Quantity"                                        AS qty,
        ol."UnitPrice"                                       AS unit_price,
        (ol."Quantity" * ol."UnitPrice" * (1 + ol."TaxRate"/100))  AS line_value
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"   ol
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"       so
          ON ol."OrderID" = so."OrderID"
),
/* -------------------------------------------------- */
/* 2.  Bring invoice-lines together with their customer */
/* -------------------------------------------------- */
INVOICE_LINES AS (
    SELECT
        si."CustomerID"                                      AS customer_id,
        si."InvoiceID"                                       AS invoice_id,
        il."StockItemID"                                     AS stock_item_id,
        il."Quantity"                                        AS qty,
        il."UnitPrice"                                       AS unit_price,
        (il."Quantity" * il."UnitPrice" * (1 + il."TaxRate"/100))  AS line_value
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  il
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      si
          ON il."InvoiceID" = si."InvoiceID"
),
/* -------------------------------------------------- */
/* 3.  Check that every line (item-qty-price) appears  */
/*     the same number of times in orders and invoices */
/* -------------------------------------------------- */
LINE_COMPARISON AS (
    SELECT
        customer_id,
        stock_item_id,
        qty,
        unit_price,
        SUM(line_flag)               AS net_cnt         -- should be 0 when they match
    FROM (
        SELECT customer_id, stock_item_id, qty, unit_price,  1  AS line_flag FROM ORDER_LINES
        UNION ALL
        SELECT customer_id, stock_item_id, qty, unit_price, -1  AS line_flag FROM INVOICE_LINES
    ) x
    GROUP BY customer_id, stock_item_id, qty, unit_price
),
CUSTOMERS_LINE_MATCH AS (
    /* keep customers whose every line matches (net_cnt = 0) */
    SELECT customer_id
    FROM   LINE_COMPARISON
    GROUP  BY customer_id
    HAVING MAX(ABS(net_cnt)) = 0          -- no mismatch for any line
),
/* -------------------------------------------------- */
/* 4.  Aggregate counts & values of orders vs invoices */
/* -------------------------------------------------- */
ORDER_AGG AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id)    AS orders_cnt,
        SUM(line_value)             AS orders_val
    FROM   ORDER_LINES
    GROUP  BY customer_id
),
INVOICE_AGG AS (
    SELECT
        customer_id,
        COUNT(DISTINCT invoice_id)  AS invoices_cnt,
        SUM(line_value)             AS invoices_val
    FROM   INVOICE_LINES
    GROUP  BY customer_id
),
CUSTOMERS_AGG_MATCH AS (
    SELECT o.customer_id
    FROM   ORDER_AGG   o
    JOIN   INVOICE_AGG i USING (customer_id)
    WHERE  o.orders_cnt  = i.invoices_cnt
      AND  ABS(o.orders_val - i.invoices_val) < 0.0001   -- identical total value
)
/* -------------------------------------------------- */
/* 5.  Final answer – how many customers satisfy BOTH */
/*     the line-level match and the aggregate match    */
/* -------------------------------------------------- */
SELECT COUNT(*) AS matching_customers
FROM   CUSTOMERS_LINE_MATCH
WHERE  customer_id IN (SELECT customer_id FROM CUSTOMERS_AGG_MATCH);