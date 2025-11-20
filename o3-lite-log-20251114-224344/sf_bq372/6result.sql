WITH lost_orders AS (  /* Orders that never became invoices */
    SELECT 
        o."OrderID",
        o."CustomerID"
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"      AS o
    LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES" AS i
           ON o."OrderID" = i."OrderID"
    WHERE i."OrderID" IS NULL
), 
lost_order_values AS ( /* Value of every lost order = Σ(Quantity * UnitPrice) */
    SELECT 
        lo."OrderID",
        lo."CustomerID",
        SUM(ol."Quantity" * ol."UnitPrice") AS order_value
    FROM lost_orders                                                   AS lo
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"  AS ol
         ON lo."OrderID" = ol."OrderID"
    GROUP BY 
        lo."OrderID",
        lo."CustomerID"
), 
category_values AS (   /* Attach customer category to each lost order value */
    SELECT 
        c."CustomerCategoryID",
        lv.order_value
    FROM lost_order_values                                             AS lv
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERS"   AS cu
         ON lv."CustomerID" = cu."CustomerID"
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES" AS c
         ON cu."CustomerCategoryID" = c."CustomerCategoryID"
), 
category_max AS (      /* Maximum lost-order value per customer category */
    SELECT 
        "CustomerCategoryID",
        MAX(order_value) AS max_lost_order_value
    FROM category_values
    GROUP BY 
        "CustomerCategoryID"
), 
overall_avg AS (       /* Average of those maxima across all categories */
    SELECT 
        AVG(max_lost_order_value) AS avg_of_maxes
    FROM category_max
), 
closest AS (           /* Distance of each category’s max to the overall average */
    SELECT 
        cm."CustomerCategoryID",
        cm.max_lost_order_value,
        oa.avg_of_maxes,
        ABS(cm.max_lost_order_value - oa.avg_of_maxes) AS diff_from_avg,
        ROW_NUMBER() OVER (ORDER BY ABS(cm.max_lost_order_value - oa.avg_of_maxes)) AS rn
    FROM category_max AS cm
    CROSS JOIN overall_avg AS oa
)
SELECT 
    sc."CustomerCategoryID",
    sc."CustomerCategoryName",
    c.max_lost_order_value        AS "MAX_LOST_ORDER_VALUE",
    c.avg_of_maxes                AS "AVERAGE_MAX_LOST_ORDER_VALUE",
    c.diff_from_avg               AS "DIFFERENCE_FROM_AVERAGE"
FROM closest                         AS c
JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES" AS sc
     ON c."CustomerCategoryID" = sc."CustomerCategoryID"
WHERE c.rn = 1;   -- category whose max lost order value is closest to the overall average