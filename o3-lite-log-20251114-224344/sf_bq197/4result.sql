WITH order_items_complete AS (
    SELECT
        TO_CHAR(TO_TIMESTAMP("oi"."created_at" / 1000000), 'YYYY-MM')     AS "month",
        "p"."name"                                                      AS "product_name",
        "p"."brand"                                                     AS "brand",
        "p"."category"                                                  AS "category",
        COUNT(*)                                                        AS "total_sales",
        SUM("oi"."sale_price")                                          AS "total_revenue",
        'Complete'                                                      AS "order_status"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     AS "p"
          ON "oi"."product_id" = "p"."id"
    -- keep only completed order items with a non-null brand
    WHERE "oi"."status" = 'Complete'
      AND "p"."brand" IS NOT NULL
      AND TO_TIMESTAMP("oi"."created_at" / 1000000) < DATE '2024-07-01'
    GROUP BY
        TO_CHAR(TO_TIMESTAMP("oi"."created_at" / 1000000), 'YYYY-MM'),
        "p"."name",
        "p"."brand",
        "p"."category"
),

monthly_best_sellers AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY "month"
            ORDER BY "total_sales" DESC, "total_revenue" DESC
        )  AS rn
    FROM order_items_complete
)

SELECT
    "month",
    "product_name",
    "brand",
    "category",
    "total_sales",
    ROUND("total_revenue", 2)  AS "total_revenue",
    "order_status"
FROM monthly_best_sellers
WHERE rn = 1
ORDER BY "month";