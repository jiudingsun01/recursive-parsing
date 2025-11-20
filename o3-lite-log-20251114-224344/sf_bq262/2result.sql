WITH order_data AS (
    /* 1.  Gather every order-item between 2019-06-01 and 2019-12-31
           together with its product category, sale price and cost                           */
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("o"."created_at" / 1000000)
        )                                          AS "order_month",
        "o"."order_id"                             AS "order_id",
        "p"."category"                             AS "product_category",
        "oi"."sale_price"                          AS "sale_price",
        "p"."cost"                                 AS "unit_cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"        AS "o"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"   AS "oi"
          ON "o"."order_id" = "oi"."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      AS "p"
          ON "p"."id" = "oi"."product_id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_NTZ("o"."created_at" / 1000000))
          BETWEEN '2019-06-01' AND '2019-12-31'
), 
/* 2.  Monthly aggregates per product category */
monthly_agg AS (
    SELECT
        "order_month",
        "product_category",
        COUNT(DISTINCT "order_id")                          AS "total_orders",
        SUM("sale_price")                                   AS "total_revenue",
        SUM("sale_price" - "unit_cost")                     AS "total_profit"
    FROM order_data
    GROUP BY
        "order_month",
        "product_category"
),
/* 3.  Calculate month-over-month (MoM) growth using LAG – June is the base */
with_growth AS (
    SELECT
        "order_month",
        "product_category",
        "total_orders",
        "total_revenue",
        "total_profit",
        ( "total_orders" 
          - LAG("total_orders") OVER (PARTITION BY "product_category" ORDER BY "order_month") )
          / NULLIF( LAG("total_orders") OVER (PARTITION BY "product_category" ORDER BY "order_month"), 0)
          AS "orders_mom_growth_rate",
        ( "total_revenue" 
          - LAG("total_revenue") OVER (PARTITION BY "product_category" ORDER BY "order_month") )
          / NULLIF( LAG("total_revenue") OVER (PARTITION BY "product_category" ORDER BY "order_month"), 0)
          AS "revenue_mom_growth_rate",
        ( "total_profit" 
          - LAG("total_profit") OVER (PARTITION BY "product_category" ORDER BY "order_month") )
          / NULLIF( LAG("total_profit") OVER (PARTITION BY "product_category" ORDER BY "order_month"), 0)
          AS "profit_mom_growth_rate"
    FROM monthly_agg
)
/* 4.  Final output: July–December 2019, rounded to four decimals, ordered by month & category */
SELECT
    TO_CHAR("order_month", 'YYYY-MM')                         AS "month",
    "product_category",
    "total_orders",
    ROUND("total_revenue", 4)                                 AS "total_revenue",
    ROUND("total_profit", 4)                                  AS "total_profit",
    ROUND("orders_mom_growth_rate" * 100, 4)                  AS "orders_mom_growth_pct",
    ROUND("revenue_mom_growth_rate" * 100, 4)                 AS "revenue_mom_growth_pct",
    ROUND("profit_mom_growth_rate" * 100, 4)                  AS "profit_mom_growth_pct"
FROM with_growth
WHERE "order_month" >= '2019-07-01'   -- omit June from final display
ORDER BY
    "month",
    "product_category";