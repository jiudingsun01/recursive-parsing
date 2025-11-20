/*  Monthly performance report per product category for orders
    that were completed and delivered before 2022-01-01           */

WITH delivered_items AS (
    /* 1.  Pick only items whose status is ‘Complete’ and that
          were delivered before 2022-01-01.  Convert the
          micro-seconds time-stamp into a real TIMESTAMP.          */
    SELECT
        OI."order_id",
        P."category"                              AS "product_category",
        P."cost"                                  AS "unit_cost",
        OI."sale_price",
        TO_TIMESTAMP(OI."delivered_at" / 1000000) AS "delivered_ts"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  OI
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     P
          ON OI."product_id" = P."id"
    WHERE OI."status" = 'Complete'
      AND OI."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP(OI."delivered_at" / 1000000) < '2022-01-01'
),

monthly_agg AS (
    /* 2.  Aggregate by category and month of delivery.            */
    SELECT
        "product_category",
        DATE_TRUNC('month', "delivered_ts")       AS "month_start",
        SUM("sale_price")                         AS "total_revenue",
        COUNT(DISTINCT "order_id")                AS "completed_orders",
        SUM("unit_cost")                          AS "total_cost"
    FROM delivered_items
    GROUP BY
        "product_category",
        DATE_TRUNC('month', "delivered_ts")
)

SELECT
    "product_category",
    TO_CHAR("month_start", 'YYYY-MM')                                AS "year_month",
    ROUND("total_revenue", 4)                                        AS "total_revenue",
    "completed_orders",
    /* ----- month-over-month growth: revenue -------------------- */
    ROUND(
        ("total_revenue" - LAG("total_revenue") OVER (
            PARTITION BY "product_category" ORDER BY "month_start"
        )
        )
        / NULLIF(
            LAG("total_revenue") OVER (
                PARTITION BY "product_category" ORDER BY "month_start"
            ), 0
        ) * 100
    , 4)                                                             AS "revenue_mom_growth_pct",
    /* ----- month-over-month growth: orders --------------------- */
    ROUND(
        ("completed_orders" - LAG("completed_orders") OVER (
            PARTITION BY "product_category" ORDER BY "month_start"
        )
        )
        / NULLIF(
            LAG("completed_orders") OVER (
                PARTITION BY "product_category" ORDER BY "month_start"
            ), 0
        ) * 100
    , 4)                                                             AS "orders_mom_growth_pct",
    /* ----- cost / profit metrics -------------------------------- */
    ROUND("total_cost", 4)                                           AS "total_cost",
    ROUND("total_revenue" - "total_cost", 4)                         AS "total_profit",
    ROUND(
        ("total_revenue" - "total_cost") / NULLIF("total_cost", 0)
    , 4)                                                             AS "profit_to_cost_ratio"
FROM monthly_agg
ORDER BY
    "product_category",
    "month_start";