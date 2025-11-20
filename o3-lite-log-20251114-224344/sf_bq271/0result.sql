WITH
/* 1. Orders placed in 2021 */
orders_2021 AS (
    SELECT
        "order_id",
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at" / 1000000)) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE DATE_PART('year', TO_TIMESTAMP_NTZ("created_at" / 1000000)) = 2021
),

/* 2. Users who registered in 2021 */
users_2021 AS (
    SELECT
        "id"      AS "user_id",
        "country"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE DATE_PART('year', TO_TIMESTAMP_NTZ("created_at" / 1000000)) = 2021
),

/* 3. Inventory items created in 2021 */
inventory_2021 AS (
    SELECT
        "id" AS "inventory_item_id",
        "product_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"
    WHERE DATE_PART('year', TO_TIMESTAMP_NTZ("created_at" / 1000000)) = 2021
),

/* 4. Product reference */
product_ref AS (
    SELECT
        "id"            AS "product_id",
        "retail_price",
        "cost",
        "department",
        "category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"
)

SELECT
    TO_CHAR(o.order_month, 'YYYY-MM')                     AS "order_month",
    u."country"                                           AS "country",
    p."department"                                        AS "product_department",
    p."category"                                          AS "product_category",
    COUNT(DISTINCT o."order_id")                          AS "number_of_orders",
    COUNT(DISTINCT o."user_id")                           AS "number_of_unique_purchasers",
    ROUND(SUM(p."retail_price" - p."cost"), 4)            AS "profit"
FROM orders_2021 o
JOIN users_2021     u ON o."user_id" = u."user_id"
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi 
     ON oi."order_id" = o."order_id"
JOIN inventory_2021  i ON oi."inventory_item_id" = i."inventory_item_id"
JOIN product_ref     p ON oi."product_id" = p."product_id"
GROUP BY
    TO_CHAR(o.order_month, 'YYYY-MM'),
    u."country",
    p."department",
    p."category"
ORDER BY
    "order_month",
    "country",
    "product_department",
    "product_category";