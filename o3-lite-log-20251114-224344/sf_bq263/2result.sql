WITH "ORDER_INFO" AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("ORDERS"."created_at" / 1000000)) AS "ORDER_MONTH",
        "ORDER_ITEMS"."sale_price"                                         AS "SALE_PRICE",
        "PRODUCTS"."cost"                                                  AS "PRODUCT_COST",
        "ORDERS"."order_id"                                                AS "ORDER_ID"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"        AS "ORDERS"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"   AS "ORDER_ITEMS"
         ON "ORDER_ITEMS"."order_id" = "ORDERS"."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      AS "PRODUCTS"
         ON "PRODUCTS"."id" = "ORDER_ITEMS"."product_id"
    WHERE "ORDERS"."status" = 'Complete'
      AND "ORDER_ITEMS"."status" = 'Complete'
      AND "PRODUCTS"."category" = 'Sleep & Lounge'
      AND TO_DATE(TO_TIMESTAMP("ORDERS"."created_at" / 1000000)) 
          BETWEEN '2023-01-01' AND '2023-12-31'
)

SELECT
    "ORDER_MONTH",
    ROUND(SUM("SALE_PRICE"), 4)                                                         AS "TOTAL_SALES",
    ROUND(SUM("PRODUCT_COST"), 4)                                                       AS "TOTAL_COST",
    COUNT(DISTINCT "ORDER_ID")                                                          AS "NUM_COMPLETE_ORDERS",
    ROUND(SUM("SALE_PRICE") - SUM("PRODUCT_COST"), 4)                                   AS "TOTAL_PROFIT",
    ROUND( (SUM("SALE_PRICE") - SUM("PRODUCT_COST")) / NULLIF(SUM("PRODUCT_COST"), 0), 4) 
                                                                                        AS "PROFIT_TO_COST_RATIO"
FROM "ORDER_INFO"
GROUP BY "ORDER_MONTH"
ORDER BY "ORDER_MONTH";