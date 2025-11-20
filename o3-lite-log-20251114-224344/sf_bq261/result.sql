WITH item_details AS (   -- 1.  Order-level detail with profit per item
    SELECT
        TO_CHAR(TO_TIMESTAMP_NTZ("oi"."created_at"/1000000), 'YYYY-MM')                         AS "month",
        "p"."id"                                                                               AS "product_id",
        "p"."name"                                                                             AS "product_name",
        "p"."cost"                                                                             AS "unit_cost",
        "oi"."sale_price"                                                                      AS "sale_price",
        ("oi"."sale_price" - "p"."cost")                                                       AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"          AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"             AS "p"
          ON "oi"."product_id" = "p"."id"
    WHERE TO_TIMESTAMP_NTZ("oi"."created_at"/1000000) < '2024-01-01'          -- exclude Jan-2024 and later
), 

monthly_product_agg AS ( -- 2.  Aggregate totals per month & product
    SELECT
        "month",
        "product_id",
        "product_name",
        SUM("unit_cost")                                            AS "total_cost",
        SUM("profit")                                               AS "total_profit"
    FROM item_details
    GROUP BY
        "month",
        "product_id",
        "product_name"
), 

ranked AS (            -- 3.  Rank products by monthly total profit
    SELECT
        "month",
        "product_id",
        "product_name",
        "total_cost",
        "total_profit",
        ROW_NUMBER() OVER (PARTITION BY "month"
                           ORDER BY "total_profit" DESC, "product_id") AS rn
    FROM monthly_product_agg
)

-- 4.  Select top-profit product for each month
SELECT
    "month",
    "product_id",
    "product_name",
    ROUND("total_cost", 4)   AS "total_cost",
    ROUND("total_profit",4)  AS "total_profit"
FROM ranked
WHERE rn = 1
ORDER BY "month";