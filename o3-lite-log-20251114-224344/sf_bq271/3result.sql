WITH "USERS_2021" AS (
    SELECT 
        "id"      AS "USER_ID",
        "country" AS "COUNTRY"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at", 6))
          BETWEEN '2021-01-01' AND '2021-12-31'
),
"ORDERS_2021" AS (
    SELECT 
        "order_id"  AS "ORDER_ID",
        "user_id"   AS "USER_ID",
        DATE_TRUNC('month', TO_DATE(TO_TIMESTAMP_NTZ("created_at", 6))) 
                    AS "ORDER_MONTH"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at", 6))
          BETWEEN '2021-01-01' AND '2021-12-31'
),
"INVENTORY_2021" AS (
    SELECT 
        "id"                    AS "INVENTORY_ITEM_ID",
        "product_department"    AS "PRODUCT_DEPARTMENT",
        "product_category"      AS "PRODUCT_CATEGORY",
        "cost"                  AS "COST",
        "product_retail_price"  AS "RETAIL_PRICE"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at", 6))
          BETWEEN '2021-01-01' AND '2021-12-31'
),
"ORDER_ITEMS_2021" AS (
    SELECT 
        o."ORDER_MONTH",
        o."ORDER_ID",
        o."USER_ID",
        oi."inventory_item_id"  AS "INVENTORY_ITEM_ID"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    JOIN "ORDERS_2021" o
      ON oi."order_id" = o."ORDER_ID"
    WHERE oi."inventory_item_id" IN (
        SELECT "INVENTORY_ITEM_ID" FROM "INVENTORY_2021"
    )
)

SELECT
    oi."ORDER_MONTH"                              AS "month",
    u."COUNTRY"                                   AS "country",
    inv."PRODUCT_DEPARTMENT"                      AS "product_department",
    inv."PRODUCT_CATEGORY"                        AS "product_category",
    COUNT(DISTINCT oi."ORDER_ID")                 AS "number_of_orders",
    COUNT(DISTINCT oi."USER_ID")                  AS "unique_purchasers",
    ROUND(SUM(inv."RETAIL_PRICE" - inv."COST"), 4) AS "profit"
FROM "ORDER_ITEMS_2021"             oi
JOIN "USERS_2021"                   u   ON oi."USER_ID" = u."USER_ID"
JOIN "INVENTORY_2021"               inv ON oi."INVENTORY_ITEM_ID" = inv."INVENTORY_ITEM_ID"
GROUP BY
    oi."ORDER_MONTH",
    u."COUNTRY",
    inv."PRODUCT_DEPARTMENT",
    inv."PRODUCT_CATEGORY"
ORDER BY
    oi."ORDER_MONTH",
    u."COUNTRY",
    inv."PRODUCT_DEPARTMENT",
    inv."PRODUCT_CATEGORY";