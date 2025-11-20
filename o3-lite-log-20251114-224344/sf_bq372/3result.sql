WITH lost_orders AS (   -- orders that were never invoiced
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"   o
    LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES" i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),
order_values AS (       -- total (incl. tax) value of every lost order
    SELECT  lo."OrderID",
            lo."CustomerID",
            SUM(ol."Quantity" * ol."UnitPrice" * (1 + ol."TaxRate" / 100)) AS order_value
    FROM    lost_orders                                             lo
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES" ol
           ON lo."OrderID" = ol."OrderID"
    GROUP BY lo."OrderID",
             lo."CustomerID"
),
category_lost_values AS ( -- attach customer category to every lost order value
    SELECT  ov.order_value,
            c."CustomerCategoryID"
    FROM    order_values                                          ov
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERS"           cst
           ON ov."CustomerID" = cst."CustomerID"
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES"  c
           ON cst."CustomerCategoryID" = c."CustomerCategoryID"
),
category_max AS (        -- maximum lost-order value per customer category
    SELECT  "CustomerCategoryID",
            MAX(order_value) AS max_lost_order_value
    FROM    category_lost_values
    GROUP BY "CustomerCategoryID"
),
overall_avg AS (         -- average of the category maxima
    SELECT AVG(max_lost_order_value) AS avg_of_maxima
    FROM   category_max
),
ranked AS (              -- distance of every category maximum from the overall average
    SELECT  cm."CustomerCategoryID",
            cm.max_lost_order_value,
            oa.avg_of_maxima,
            ABS(cm.max_lost_order_value - oa.avg_of_maxima) AS diff_to_avg
    FROM    category_max  cm
    CROSS JOIN overall_avg oa
)
SELECT  sc."CustomerCategoryName"                 AS customer_category,
        r.max_lost_order_value                    AS category_max_lost_order_value,
        r.avg_of_maxima                           AS overall_average_of_maxima,
        r.diff_to_avg                             AS distance_from_average
FROM    ranked                                     r
JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES" sc
       ON r."CustomerCategoryID" = sc."CustomerCategoryID"
ORDER BY r.diff_to_avg
LIMIT 1;