/* How many customers have the same number of Orders and Invoices
   and whose Order and Invoice values (sum of Quantity*UnitPrice, i.e.  
   value **excluding** tax) are identical? */

WITH  
/* -------------------------------------------------------------- */
/* 1. Aggregate information coming from Sales Orders              */
orders_agg AS (  
    SELECT
        o."CustomerID",
        COUNT(DISTINCT o."OrderID")          AS "order_count",
        SUM(ol."Quantity" * ol."UnitPrice")  AS "order_value"
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"       AS o
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"   AS ol
          ON o."OrderID" = ol."OrderID"
    GROUP BY
        o."CustomerID"
),  

/* -------------------------------------------------------------- */
/* 2. Aggregate information coming from Sales Invoices            */
invoices_agg AS (  
    SELECT
        i."CustomerID",
        COUNT(DISTINCT i."InvoiceID")         AS "invoice_count",
        SUM(il."Quantity" * il."UnitPrice")   AS "invoice_value"
    FROM  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"      AS i
    JOIN  WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICELINES"  AS il
          ON i."InvoiceID" = il."InvoiceID"
    GROUP BY
        i."CustomerID"
),  

/* -------------------------------------------------------------- */
/* 3. Keep only customers whose counts and values match exactly   */
matching_customers AS (  
    SELECT
        o."CustomerID"
    FROM        orders_agg   AS o
    INNER JOIN  invoices_agg AS i
           ON   o."CustomerID" = i."CustomerID"
    WHERE  o."order_count"  = i."invoice_count"
       AND ROUND(o."order_value", 2) = ROUND(i."invoice_value", 2)
)  

/* -------------------------------------------------------------- */
/* 4. Final answer: how many such customers?                      */
SELECT COUNT(*) AS "NUMBER_OF_MATCHING_CUSTOMERS"
FROM   matching_customers;