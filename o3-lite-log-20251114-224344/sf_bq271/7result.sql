WITH
/* 1. Orders placed during 2021 */
orders_2021 AS (
    SELECT
        "order_id",
        "user_id",
        TO_TIMESTAMP_LTZ("created_at" / 1000000) AS order_ts
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE DATE_PART('year', TO_TIMESTAMP_LTZ("created_at" / 1000000)) = 2021
),

/* 2. Users who registered in 2021 */
users_2021 AS (
    SELECT
        "id"       AS "USER_ID",
        "country"  AS "COUNTRY"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE DATE_PART('year', TO_TIMESTAMP_LTZ("created_at" / 1000000)) = 2021
),

/* 3. Inventory items created in 2021 */
inventory_2021 AS (
    SELECT
        "id"                    AS "INVENTORY_ITEM_ID",
        "product_department"    AS "PRODUCT_DEPARTMENT",
        "product_category"      AS "PRODUCT_CATEGORY",
        "product_retail_price",
        "cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"
    WHERE DATE_PART('year', TO_TIMESTAMP_LTZ("created_at" / 1000000)) = 2021
)

SELECT
    TO_CHAR(DATE_TRUNC('month', o.order_ts), 'YYYY-MM')     AS "ORDER_MONTH",
    u."COUNTRY"                                            AS "COUNTRY",
    i."PRODUCT_DEPARTMENT"                                 AS "PRODUCT_DEPARTMENT",
    i."PRODUCT_CATEGORY"                                   AS "PRODUCT_CATEGORY",
    COUNT(DISTINCT o."order_id")                           AS "NUM_ORDERS",
    COUNT(DISTINCT o."user_id")                            AS "UNIQUE_PURCHASERS",
    ROUND(SUM(i."product_retail_price" - i."cost"), 4)     AS "PROFIT"
FROM orders_2021 o
JOIN users_2021 u
      ON o."user_id" = u."USER_ID"
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
      ON oi."order_id" = o."order_id"
JOIN inventory_2021 i
      ON oi."inventory_item_id" = i."INVENTORY_ITEM_ID"
GROUP BY
    1, 2, 3, 4
ORDER BY
    1, 2, 3, 4;