/*=====================================================================
  Monthly 2021 performance by country-department-category 
  – only includes:
      • orders created in 2021
      • users registered in 2021
      • inventory items created in 2021
   Metrics:
      – number of orders
      – number of unique purchasers
      – profit = Σ(retail_price – cost)
=====================================================================*/
WITH

-- Users who registered in 2021
"USER_2021" AS (
    SELECT 
        "id",
        "country"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "created_at" >= 1609459200000000      -- 2021-01-01 00:00:00
      AND "created_at" <  1640995200000000      -- 2022-01-01 00:00:00
),

-- Orders placed in 2021
"ORDERS_2021" AS (
    SELECT
        "order_id",
        "user_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at"/1000000)) AS "ORDER_MONTH"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "created_at" >= 1609459200000000      -- 2021-01-01
      AND "created_at" <  1640995200000000      -- 2022-01-01
),

-- Inventory items created in 2021
"INV_2021" AS (
    SELECT 
        "id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"
    WHERE "created_at" >= 1609459200000000
      AND "created_at" <  1640995200000000
),

-- Combine everything and compute per-item profit
"BASE" AS (
    SELECT
        o."ORDER_MONTH",
        u."country"            AS "COUNTRY",
        p."department"         AS "DEPARTMENT",
        p."category"           AS "CATEGORY",
        oi."order_id"          AS "ORDER_ID",
        oi."user_id"           AS "USER_ID",
        (p."retail_price" - p."cost") AS "PROFIT_PER_ITEM"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"        oi
    JOIN "ORDERS_2021"                                             o  ON oi."order_id"          = o."order_id"
    JOIN "USER_2021"                                               u  ON oi."user_id"           = u."id"
    JOIN "INV_2021"                                                ii ON oi."inventory_item_id" = ii."id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"           p  ON oi."product_id"        = p."id"
)

SELECT
    TO_CHAR("ORDER_MONTH", 'YYYY-MM')              AS "order_month",
    "COUNTRY"                                      AS "user_country",
    "DEPARTMENT"                                   AS "product_department",
    "CATEGORY"                                     AS "product_category",
    COUNT(DISTINCT "ORDER_ID")                     AS "num_orders",
    COUNT(DISTINCT "USER_ID")                      AS "num_unique_purchasers",
    ROUND(SUM("PROFIT_PER_ITEM"), 4)               AS "profit"
FROM "BASE"
GROUP BY
    "ORDER_MONTH",
    "COUNTRY",
    "DEPARTMENT",
    "CATEGORY"
ORDER BY
    "ORDER_MONTH",
    "COUNTRY",
    "DEPARTMENT",
    "CATEGORY";