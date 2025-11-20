WITH lost_orders AS (   -- Orders that never became invoices
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERS"     o
    LEFT JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES" i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),
order_values AS (       -- Total value of each lost order
    SELECT  lo."OrderID",
            lo."CustomerID",
            SUM(ol."Quantity" * ol."UnitPrice")            AS "OrderValue"
    FROM    lost_orders                                                   lo
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERLINES" ol
           ON lo."OrderID" = ol."OrderID"
    GROUP BY lo."OrderID",
             lo."CustomerID"
),
category_max AS (       -- Maximum lost-order value per customer category
    SELECT  cc."CustomerCategoryID",
            cc."CustomerCategoryName",
            MAX(ov."OrderValue")                           AS "MaxLostOrderValue"
    FROM    order_values                                                     ov
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERS"        c
           ON ov."CustomerID" = c."CustomerID"
    JOIN    "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERCATEGORIES" cc
           ON c."CustomerCategoryID" = cc."CustomerCategoryID"
    GROUP BY cc."CustomerCategoryID",
             cc."CustomerCategoryName"
),
overall_avg AS (        -- Average of those maxima
    SELECT AVG("MaxLostOrderValue") AS "AvgMaxLostOrderValue"
    FROM   category_max
),
ranked_categories AS (  -- Difference from average for each category
    SELECT  cm.*,
            oa."AvgMaxLostOrderValue",
            ABS(cm."MaxLostOrderValue" - oa."AvgMaxLostOrderValue") AS "DiffFromAvg",
            ROW_NUMBER() OVER (ORDER BY ABS(cm."MaxLostOrderValue" - oa."AvgMaxLostOrderValue")) AS rn
    FROM    category_max  cm
    CROSS JOIN overall_avg oa
)
-- Category whose maximum lost-order value is closest to the overall average
SELECT  "CustomerCategoryID",
        "CustomerCategoryName",
        "MaxLostOrderValue",
        "AvgMaxLostOrderValue",
        "DiffFromAvg"
FROM    ranked_categories
WHERE   rn = 1;