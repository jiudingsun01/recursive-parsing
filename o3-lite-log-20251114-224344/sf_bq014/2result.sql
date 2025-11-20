WITH "valid_orders" AS (
    SELECT
        "order_id",
        "user_id",
        "created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "status" <> 'Cancelled'
      AND "returned_at" IS NULL
),
"first_orders" AS (
    SELECT
        t."user_id",
        t."order_id"
    FROM (
        SELECT
            "user_id",
            "order_id",
            "created_at",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS "rn"
        FROM "valid_orders"
    ) AS t
    WHERE t."rn" = 1
),
"order_items_with_category" AS (
    SELECT
        fo."user_id",
        fo."order_id",
        p."category",
        oi."sale_price"
    FROM "first_orders" fo
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
      ON oi."order_id" = fo."order_id"
     AND oi."status" <> 'Cancelled'
     AND oi."returned_at" IS NULL
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON p."id" = oi."product_id"
),
"category_customer_counts" AS (
    SELECT
        "category",
        COUNT(DISTINCT "user_id") AS "customer_count",
        SUM("sale_price")         AS "revenue"
    FROM "order_items_with_category"
    GROUP BY "category"
),
"top_category" AS (
    SELECT "category"
    FROM "category_customer_counts"
    ORDER BY "customer_count" DESC
    LIMIT 1
)
SELECT
    ccc."category",
    ROUND(ccc."revenue", 4) AS "revenue"
FROM "category_customer_counts" ccc
JOIN "top_category" tc
  ON ccc."category" = tc."category";