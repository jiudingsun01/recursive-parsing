WITH filtered AS (   -- 1. keep only completed items delivered before 2022
    SELECT
        p."category"                                          AS "product_category",
        DATE_TRUNC('month', TO_TIMESTAMP(oi."delivered_at"/1000000))  AS "month_start",
        oi."order_id",
        oi."sale_price",
        p."cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND oi."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP(oi."delivered_at"/1000000) < '2022-01-01'
),                                                          -- 2. aggregate to month-category level
agg AS (
    SELECT
        "product_category",
        "month_start",
        SUM("sale_price")                    AS "total_revenue",
        COUNT(DISTINCT "order_id")           AS "total_completed_orders",
        SUM("cost")                          AS "total_cost"
    FROM filtered
    GROUP BY
        "product_category",
        "month_start"
),                                                          -- 3. add profit & MoM growth metrics
final AS (
    SELECT
        "product_category",
        TO_CHAR("month_start", 'YYYY-MM')                                AS "year_month",
        ROUND("total_revenue",4)                                         AS "total_revenue",
        "total_completed_orders",
        ROUND("total_cost",4)                                            AS "total_cost",
        ROUND("total_revenue" - "total_cost",4)                          AS "total_profit",
        ROUND(
              ("total_revenue" - "total_cost") /
              NULLIF("total_cost",0) * 100 ,4)                           AS "profit_to_cost_ratio_pct",
        ROUND(
              ( "total_revenue"
                - LAG("total_revenue") OVER (PARTITION BY "product_category"
                                             ORDER BY "month_start") )
              / NULLIF(LAG("total_revenue") OVER (PARTITION BY "product_category"
                                                   ORDER BY "month_start"),0)
              * 100 ,4)                                                  AS "mom_revenue_growth_pct",
        ROUND(
              ( "total_completed_orders"
                - LAG("total_completed_orders") OVER (PARTITION BY "product_category"
                                                       ORDER BY "month_start") )
              / NULLIF(LAG("total_completed_orders") OVER (PARTITION BY "product_category"
                                                           ORDER BY "month_start"),0)
              * 100 ,4)                                                  AS "mom_order_growth_pct"
    FROM agg
)
SELECT *
FROM final
ORDER BY
    "product_category",
    "year_month";