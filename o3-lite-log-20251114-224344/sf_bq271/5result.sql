/*  Monthly orders, unique purchasers, and profit for 2021
    – orders placed in 2021
    – buyers who registered in 2021
    – inventory items created in 2021
    – results grouped by month, country, product_department, product_category   */

WITH

/* ------------------------------------------------------------------ */
/* 1. 2021 orders (filter with epoch-microsecond range for efficiency) */
orders_2021 AS (
    SELECT
        "order_id",
        "user_id",
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("created_at" / 1e6)
        )                               AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "created_at" >= 1609459200000000   -- 2021-01-01 00:00:00 UTC
      AND "created_at" <  1640995200000000   -- 2022-01-01 00:00:00 UTC
),

/* ------------------------------------------------------------------ */
/* 2. Users who registered in 2021                                     */
users_2021 AS (
    SELECT
        "id"        AS user_id,
        "country"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "created_at" >= 1609459200000000   -- 2021-01-01
      AND "created_at" <  1640995200000000   -- 2022-01-01
),

/* ------------------------------------------------------------------ */
/* 3. Inventory items created in 2021                                  */
inventory_2021 AS (
    SELECT
        "id"                          AS inventory_item_id,
        "product_id",
        "cost",
        "product_retail_price",
        "product_department",
        "product_category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"
    WHERE "created_at" >= 1609459200000000   -- 2021-01-01
      AND "created_at" <  1640995200000000   -- 2022-01-01
),

/* ------------------------------------------------------------------ */
/* 4. Relevant order items (those belonging to 2021 orders)            */
order_items_filtered AS (
    SELECT
        oi."order_id",
        oi."inventory_item_id",
        oi."user_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    WHERE oi."order_id" IN (SELECT "order_id" FROM orders_2021)
)

/* ------------------------------------------------------------------ */
/* 5. Combine and aggregate                                            */
SELECT
    TO_CHAR(o.order_month, 'YYYY-MM')              AS "month",
    u."country"                                    AS "country",
    i."product_department"                         AS "product_department",
    i."product_category"                           AS "product_category",
    COUNT(DISTINCT o."order_id")                   AS "number_of_orders",
    COUNT(DISTINCT o."user_id")                    AS "unique_purchasers",
    ROUND(SUM(i."product_retail_price" - i."cost"), 4) AS "profit"
FROM orders_2021              o
JOIN order_items_filtered     oi ON o."order_id" = oi."order_id"
JOIN users_2021               u  ON o."user_id" = u.user_id
JOIN inventory_2021           i  ON i.inventory_item_id = oi."inventory_item_id"
GROUP BY
    o.order_month,
    u."country",
    i."product_department",
    i."product_category"
ORDER BY
    o.order_month,
    u."country",
    i."product_department",
    i."product_category";