WITH order_items_enriched AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000))                           AS "month_start",
        "oi"."product_id"                                                                           AS "product_id",
        "p"."name"                                                                                  AS "product_name",
        "p"."cost"                                                                                  AS "unit_cost",
        COALESCE("oi"."sale_price", 0)                                                              AS "sale_price",
        COALESCE("oi"."sale_price", 0) - "p"."cost"                                                 AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     AS "p"
          ON "p"."id" = "oi"."product_id"
    WHERE TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000) < '2024-01-01'
),
monthly_product_agg AS (
    SELECT
        "month_start",
        "product_id",
        "product_name",
        SUM("unit_cost")                     AS "total_cost",
        SUM("profit")                        AS "total_profit"
    FROM order_items_enriched
    GROUP BY
        "month_start",
        "product_id",
        "product_name"
),
monthly_top_product AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "month_start"
                           ORDER BY "total_profit" DESC)    AS "rn"
    FROM monthly_product_agg
)
SELECT
    TO_CHAR("month_start", 'YYYY-MM')        AS "month",
    "product_id",
    "product_name",
    ROUND("total_cost",   4)                 AS "total_cost",
    ROUND("total_profit", 4)                 AS "total_profit"
FROM monthly_top_product
WHERE "rn" = 1
ORDER BY "month_start";