WITH monthly AS (
    /* 1.  Aggregate June–December 2019 results by month & product category */
    SELECT
        TO_CHAR(DATE_TRUNC('month',
                 TO_TIMESTAMP_NTZ("oi"."created_at"/1000000)   -- micro-seconds → seconds → timestamp
               ), 'YYYY-MM')                             AS "month",
        "p"."category"                                   AS "product_category",
        COUNT(DISTINCT "oi"."order_id")                  AS "total_orders",
        SUM("oi"."sale_price")                           AS "total_revenue",
        SUM("oi"."sale_price" - "p"."cost")              AS "total_profit"
    FROM  THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  AS "oi"
    JOIN  THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     AS "p"
          ON "oi"."product_id" = "p"."id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_NTZ("oi"."created_at"/1000000))
              BETWEEN DATE '2019-06-01' AND DATE '2019-12-01'
    GROUP BY
        1, 2
), momo AS (
    /* 2.  Compute month-over-month growth using previous month (June is the base) */
    SELECT
        m.*,
        LAG("total_orders")  OVER (PARTITION BY "product_category" ORDER BY "month") AS "prev_orders",
        LAG("total_revenue") OVER (PARTITION BY "product_category" ORDER BY "month") AS "prev_revenue",
        LAG("total_profit")  OVER (PARTITION BY "product_category" ORDER BY "month") AS "prev_profit"
    FROM monthly m
)
SELECT
    "month",
    "product_category",
    "total_orders",
    ROUND("total_revenue", 4)                          AS "total_revenue",
    ROUND("total_profit", 4)                           AS "total_profit",
    ROUND( ( "total_orders"  - "prev_orders")  / NULLIF("prev_orders", 0), 4) AS "orders_mom_growth",
    ROUND( ( "total_revenue" - "prev_revenue") / NULLIF("prev_revenue",0), 4) AS "revenue_mom_growth",
    ROUND( ( "total_profit"  - "prev_profit")  / NULLIF("prev_profit",0), 4)  AS "profit_mom_growth"
FROM momo
WHERE "month" <> '2019-06'      -- omit June from final output but use it for growth base
ORDER BY
    "month",
    "product_category";