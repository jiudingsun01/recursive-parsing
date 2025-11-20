WITH
/* 1. Orders that never became invoices */
lost_orders AS (
    SELECT  o."OrderID",
            o."CustomerID"
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERS"   o
    LEFT JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_INVOICES" i
           ON o."OrderID" = i."OrderID"
    WHERE   i."OrderID" IS NULL
),

/* 2. Value (incl. tax) of every lost order */
lost_order_values AS (
    SELECT  lo."OrderID",
            lo."CustomerID",
            SUM(ol."Quantity" * ol."UnitPrice" * (1 + ol."TaxRate" / 100)) AS ORDER_VALUE
    FROM    lost_orders                                                    lo
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_ORDERLINES"   ol
           ON lo."OrderID" = ol."OrderID"
    GROUP BY lo."OrderID",
             lo."CustomerID"
),

/* 3. Maximum lost-order value per customer category */
category_max AS (
    SELECT  sc."CustomerCategoryID"                   AS CUSTOMER_CATEGORY_ID,
            cc."CustomerCategoryName"                 AS CUSTOMER_CATEGORY_NAME,
            MAX(lov.ORDER_VALUE)                      AS MAX_LOST_VALUE
    FROM    lost_order_values                                         lov
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERS"            sc
           ON lov."CustomerID" = sc."CustomerID"
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS."SALES_CUSTOMERCATEGORIES"   cc
           ON sc."CustomerCategoryID" = cc."CustomerCategoryID"
    GROUP BY sc."CustomerCategoryID",
             cc."CustomerCategoryName"
),

/* 4. Overall average of those maxima */
avg_of_max AS (
    SELECT AVG(MAX_LOST_VALUE) AS AVG_MAX_LOST_VALUE
    FROM   category_max
)

/* 5. Category whose maximum is closest to the average */
SELECT   CUSTOMER_CATEGORY_ID          AS "CustomerCategoryID",
         CUSTOMER_CATEGORY_NAME        AS "CustomerCategoryName",
         ROUND(MAX_LOST_VALUE , 4)     AS "MaxLostOrderValue",
         ROUND(AVG_MAX_LOST_VALUE ,4)  AS "AvgOfCategoryMaxima",
         ROUND(ABS(MAX_LOST_VALUE - AVG_MAX_LOST_VALUE),4) AS "DifferenceToAverage"
FROM     category_max
CROSS JOIN avg_of_max
ORDER BY ABS(MAX_LOST_VALUE - AVG_MAX_LOST_VALUE)
LIMIT 1;