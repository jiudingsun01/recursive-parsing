WITH order_product_month AS (

    /* 1.  Gather monthly sales & revenue for each product that was sold in a
           ‘Complete’ order and whose brand is not NULL                             */
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP("oi"."created_at" / 1000000))                    AS "MONTH_START",
        "p"."name"                                                              AS "PRODUCT_NAME",
        "p"."brand"                                                             AS "BRAND",
        "p"."category"                                                          AS "CATEGORY",
        COUNT(*)                                                                AS "TOTAL_SALES",
        SUM("oi"."sale_price")                                                  AS "TOTAL_REVENUE"
    FROM  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"        AS "oi"
    JOIN  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDERS"             AS "o"
          ON "oi"."order_id" = "o"."order_id"
    JOIN  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"           AS "p"
          ON "oi"."product_id" = "p"."id"
    WHERE "o"."status"  = 'Complete'              -- only completed orders
      AND "oi"."status" = 'Complete'              -- only completed order-items
      AND "p"."brand" IS NOT NULL                 -- exclude products with NULL brand
      AND DATE_TRUNC('month',
                     TO_TIMESTAMP("oi"."created_at" / 1000000)) < '2024-07-01'  -- before Jul-2024
    GROUP BY 1, 2, 3, 4
),

/* 2.  Rank products within each month by sales volume,
       breaking ties with higher total revenue                                    */
ranked_products AS (
    SELECT
        "MONTH_START",
        "PRODUCT_NAME",
        "BRAND",
        "CATEGORY",
        "TOTAL_SALES",
        ROUND("TOTAL_REVENUE", 2)                                                AS "TOTAL_REVENUE",
        ROW_NUMBER() OVER (PARTITION BY "MONTH_START"
                           ORDER BY "TOTAL_SALES" DESC,
                                    "TOTAL_REVENUE" DESC)                        AS "RN"
    FROM order_product_month
)

/* 3.  Pick the single top-performing product for each month                      */
SELECT
    TO_CHAR("MONTH_START", 'YYYY-MM')            AS "MONTH",
    "PRODUCT_NAME",
    "BRAND",
    "CATEGORY",
    "TOTAL_SALES",
    "TOTAL_REVENUE",
    'Complete'                                   AS "ORDER_STATUS"
FROM   ranked_products
WHERE  "RN" = 1
ORDER BY "MONTH_START";