WITH product_monthly_sales AS (
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP("oi"."created_at" / 1000000)
        )                                             AS "month",
        "p"."name"                                    AS "product_name",
        "p"."brand"                                   AS "brand",
        "p"."category"                                AS "category",
        COUNT(*)                                      AS "total_sales",
        SUM("oi"."sale_price")                        AS "total_revenue"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS        AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS             AS "o"
         ON "oi"."order_id" = "o"."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS           AS "p"
         ON "oi"."product_id" = "p"."id"
    WHERE
        "o"."status" = 'Complete'               -- only completed orders
        AND "p"."brand" IS NOT NULL             -- exclude products without a brand
        AND TO_TIMESTAMP("oi"."created_at" / 1000000) < DATE '2024-07-01'  -- before July 2024
    GROUP BY
        1, 2, 3, 4
),
ranked_products AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY "month"
            ORDER BY "total_sales" DESC, "total_revenue" DESC
        ) AS "rn"
    FROM product_monthly_sales
)
SELECT
    TO_CHAR("month", 'YYYY-MM')       AS "month",
    "product_name",
    "brand",
    "category",
    "total_sales",
    ROUND("total_revenue", 2)         AS "total_revenue",
    'Complete'                        AS "order_status"
FROM ranked_products
WHERE "rn" = 1                       -- pick the top product per month
ORDER BY "month";