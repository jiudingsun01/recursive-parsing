WITH monthly_product_profit AS (
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)
        )                                                  AS "month_start",
        "oi"."product_id"                                  AS "product_id",
        "p"."name"                                         AS "product_name",
        SUM("p"."cost")                                    AS "total_cost",
        SUM(COALESCE("oi"."sale_price",0) - "p"."cost")    AS "total_profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"    AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"       AS "p"
      ON "oi"."product_id" = "p"."id"
    GROUP BY
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)),
        "oi"."product_id",
        "p"."name"
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY "month_start"
                           ORDER BY "total_profit" DESC) AS "rn"
    FROM monthly_product_profit
    WHERE "month_start" < DATE '2024-01-01'
)
SELECT
    TO_CHAR("month_start", 'YYYY-MM')           AS "month",
    "product_id",
    "product_name",
    ROUND("total_cost", 4)                      AS "total_cost",
    ROUND("total_profit", 4)                    AS "total_profit"
FROM ranked
WHERE "rn" = 1
ORDER BY "month_start";