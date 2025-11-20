WITH lost_orders AS (   -- orders that never made it to an invoice
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"        o
    LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES"    i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),
order_values AS (       -- total (pre-tax) value of every lost order
    SELECT  lo."OrderID",
            c."CustomerCategoryID",
            SUM(ol."Quantity" * ol."UnitPrice")        AS order_value
    FROM    lost_orders                                                     lo
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"     ol
           ON lo."OrderID" = ol."OrderID"
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERS"      c
           ON lo."CustomerID" = c."CustomerID"
    GROUP BY lo."OrderID",
             c."CustomerCategoryID"
),
max_values AS (         -- maximum lost order value per customer category
    SELECT  "CustomerCategoryID",
            MAX(order_value)                       AS max_lost_value
    FROM    order_values
    GROUP BY "CustomerCategoryID"
),
avg_val AS (            -- overall average of those maxima
    SELECT AVG(max_lost_value) AS avg_max_value
    FROM   max_values
),
closest AS (            -- distance of each category’s max to the overall average
    SELECT  m."CustomerCategoryID",
            m.max_lost_value,
            a.avg_max_value,
            ABS(m.max_lost_value - a.avg_max_value) AS abs_diff
    FROM    max_values m
    CROSS JOIN avg_val  a
)
SELECT  ccat."CustomerCategoryID",
        ccat."CustomerCategoryName",
        cl.max_lost_value  AS "Max_Lost_Order_Value",
        cl.avg_max_value   AS "Overall_Avg_Of_Max_Lost_Order_Values"
FROM    closest                                  cl
LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES" ccat
       ON cl."CustomerCategoryID" = ccat."CustomerCategoryID"
ORDER BY cl.abs_diff
LIMIT 1;