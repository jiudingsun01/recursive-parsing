/* 1. Identify orders that never resulted in an invoice
   2. Compute the total value of every such “lost” order from its order-lines
   3. For every customer category find the maximum of those lost-order values
   4. Work out the average of these category-wise maxima
   5. Pick the category whose maximum is closest to that average            */
WITH lost_orders AS (   -- orders that have no matching entry in SALES_INVOICES
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERS"      o
    LEFT JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES"  i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),
order_values AS (       -- total (pre-tax) value of every lost order
    SELECT  lo."OrderID",
            lo."CustomerID",
            SUM(ol."Quantity" * ol."UnitPrice")                                   AS "OrderValue"
    FROM    lost_orders                                                           lo
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERLINES"     ol
           ON lo."OrderID" = ol."OrderID"
    GROUP BY lo."OrderID", lo."CustomerID"
),
category_max_lost AS (  -- maximum lost-order value per customer category
    SELECT  c."CustomerCategoryID",
            MAX(ov."OrderValue")                                                  AS "MaxLostOrderValue"
    FROM    order_values                                                         ov
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERS"      cus
           ON ov."CustomerID" = cus."CustomerID"
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERCATEGORIES" c
           ON cus."CustomerCategoryID" = c."CustomerCategoryID"
    GROUP BY c."CustomerCategoryID"
),
avg_max AS (            -- overall average of those maxima
    SELECT  AVG("MaxLostOrderValue") AS "AvgMaxLostValue"
    FROM    category_max_lost
),
ranked AS (             -- distance of every category’s max from the average
    SELECT  cm."CustomerCategoryID",
            cm."MaxLostOrderValue",
            a."AvgMaxLostValue",
            ABS(cm."MaxLostOrderValue" - a."AvgMaxLostValue")                    AS "DiffFromAvg"
    FROM    category_max_lost  cm
    CROSS JOIN avg_max         a
)
-- final answer: category whose max lost-order value is closest to the average
SELECT  scc."CustomerCategoryID",
        scc."CustomerCategoryName",
        r."MaxLostOrderValue",
        r."AvgMaxLostValue",
        r."DiffFromAvg"
FROM    ranked                                       r
JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERCATEGORIES" scc
       ON r."CustomerCategoryID" = scc."CustomerCategoryID"
ORDER BY r."DiffFromAvg" ASC
LIMIT 1;