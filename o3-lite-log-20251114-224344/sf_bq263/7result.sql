WITH "FILTERED" AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000))         AS "order_month",
        "oi"."sale_price"                                                         AS "sale_price",
        "p"."cost"                                                                AS "product_cost",
        "oi"."order_id"                                                           AS "order_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"          AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"               AS "o"
         ON "o"."order_id" = "oi"."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"             AS "p"
         ON "p"."id" = "oi"."product_id"
    WHERE "p"."category" = 'Sleep & Lounge'
      AND "oi"."status" = 'Complete'
      AND "o"."status"  = 'Complete'
      AND TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000) 
          BETWEEN '2023-01-01'::TIMESTAMP 
              AND '2023-12-31 23:59:59'::TIMESTAMP
)

SELECT
    TO_CHAR("order_month", 'YYYY-MM')                                    AS "month",
    ROUND(SUM("sale_price"), 4)                                          AS "total_sales",
    ROUND(SUM("product_cost"), 4)                                        AS "total_cost",
    COUNT(DISTINCT "order_id")                                           AS "number_of_complete_orders",
    ROUND(SUM("sale_price" - "product_cost"), 4)                         AS "total_profit",
    ROUND(
        SUM("sale_price" - "product_cost") / NULLIF(SUM("product_cost"), 0), 
        4
    )                                                                    AS "profit_to_cost_ratio"
FROM "FILTERED"
GROUP BY "order_month"
ORDER BY "order_month";