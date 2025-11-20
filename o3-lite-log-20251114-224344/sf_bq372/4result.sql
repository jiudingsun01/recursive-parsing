WITH lost_orders AS (   -- orders that never turned into invoices
    SELECT 
        o."OrderID",
        o."CustomerID"
    FROM "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERS"           o
    LEFT JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_INVOICES"    i
           ON o."OrderID" = i."OrderID"
    WHERE i."OrderID" IS NULL
),  
order_values AS (       -- value (incl. tax) of every lost order
    SELECT
        lo."OrderID",
        c."CustomerCategoryID",
        SUM(ol."Quantity"
            * ol."UnitPrice"
            * (1 + ol."TaxRate" / 100) )      AS order_value
    FROM lost_orders                                             lo
    JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_ORDERLINES"  ol
          ON lo."OrderID" = ol."OrderID"
    JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERS"   c
          ON lo."CustomerID" = c."CustomerID"
    GROUP BY
        lo."OrderID",
        c."CustomerCategoryID"
),  
category_max AS (       -- maximum lost-order value per customer category
    SELECT
        "CustomerCategoryID",
        MAX(order_value)              AS max_lost_order_value
    FROM order_values
    GROUP BY "CustomerCategoryID"
),  
overall_avg AS (        -- average of those maxima
    SELECT
        AVG(max_lost_order_value)     AS avg_max_lost_order_value
    FROM category_max
),  
closest_category AS (   -- category whose maximum is closest to that average
    SELECT
        cm."CustomerCategoryID",
        cm.max_lost_order_value,
        oa.avg_max_lost_order_value,
        ABS(cm.max_lost_order_value - oa.avg_max_lost_order_value) AS diff
    FROM category_max  cm
    CROSS JOIN overall_avg oa
    ORDER BY diff
    LIMIT 1
)
SELECT 
    cc."CustomerCategoryID",
    sc."CustomerCategoryName",
    ROUND(cc.max_lost_order_value, 4)       AS "MaxLostOrderValue",
    ROUND(cc.avg_max_lost_order_value, 4)   AS "AverageOfCategoryMaximums",
    ROUND(cc.diff, 4)                       AS "DifferenceToAverage"
FROM closest_category                                          cc
JOIN "WIDE_WORLD_IMPORTERS"."WIDE_WORLD_IMPORTERS"."SALES_CUSTOMERCATEGORIES" sc
  ON cc."CustomerCategoryID" = sc."CustomerCategoryID";