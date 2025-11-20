WITH lost_orders AS (
    /* Orders that never resulted in an invoice                           */
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"   o
    LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES" i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),
order_values AS (
    /* Calculate total value (ext-tax) of each lost order                 */
    SELECT  lo."OrderID",
            lo."CustomerID",
            SUM(ol."Quantity" * ol."UnitPrice")         AS order_value
    FROM    lost_orders                                             lo
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES" ol
           ON lo."OrderID" = ol."OrderID"
    GROUP BY lo."OrderID",
             lo."CustomerID"
),
category_max AS (
    /* For each customer category, keep the maximum lost-order value      */
    SELECT  c."CustomerCategoryID",
            cat."CustomerCategoryName",
            MAX(ov.order_value)                       AS max_lost_order_value
    FROM    order_values                                        ov
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERS"          c
           ON ov."CustomerID" = c."CustomerID"
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES" cat
           ON c."CustomerCategoryID" = cat."CustomerCategoryID"
    GROUP BY c."CustomerCategoryID",
             cat."CustomerCategoryName"
),
average_val AS (
    /* Overall average of those maxima                                    */
    SELECT AVG(max_lost_order_value) AS avg_max_value
    FROM   category_max
),
closest AS (
    /* Distance from each category’s max to that overall average          */
    SELECT cm.*,
           av.avg_max_value,
           ABS(cm.max_lost_order_value - av.avg_max_value) AS diff
    FROM   category_max cm
    CROSS  JOIN average_val av
)
SELECT  "CustomerCategoryID",
        "CustomerCategoryName",
        ROUND(max_lost_order_value, 4) AS max_lost_order_value,
        ROUND(avg_max_value, 4)        AS avg_of_max_values,
        ROUND(diff, 4)                 AS difference_from_avg
FROM    closest
ORDER BY diff
LIMIT 1;