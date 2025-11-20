WITH order_item_months AS (
    /* 1.  Join ORDER_ITEMS with PRODUCTS to bring in product cost and name.
          2.  Convert micro-second epoch to a Snowflake timestamp, truncate to month.
          3.  Keep only records whose creation date is before 2024-01-01.
          4.  Aggregate per month & product to get total cost and profit.            */
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)
        )                                AS "month",
        "oi"."product_id"                AS "product_id",
        MAX("p"."name")                  AS "product_name",
        SUM("p"."cost")                  AS "total_cost",
        SUM("oi"."sale_price" - "p"."cost") AS "total_profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"   AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      AS "p"
      ON "oi"."product_id" = "p"."id"
    WHERE "oi"."created_at" < 1704067200000000      -- 2024-01-01 00:00:00 UTC in µs
    GROUP BY
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)),
        "oi"."product_id"
),
ranked AS (
    /* Rank products within each month by total profit (highest first) */
    SELECT
        "month",
        "product_id",
        "product_name",
        "total_cost",
        "total_profit",
        ROW_NUMBER() OVER (PARTITION BY "month"
                           ORDER BY "total_profit" DESC) AS "rn"
    FROM order_item_months
)
SELECT
    TO_CHAR("month", 'YYYY-MM') AS "month",
    "product_id",
    "product_name",
    ROUND("total_cost", 4)      AS "total_cost",
    ROUND("total_profit", 4)    AS "total_profit"
FROM ranked
WHERE "rn" = 1
ORDER BY "month";