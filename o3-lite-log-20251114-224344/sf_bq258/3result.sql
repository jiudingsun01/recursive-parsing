WITH order_items_filtered AS (   -- 1. keep only completed items delivered before 2022
    SELECT 
        "order_id",
        "product_id",
        "sale_price",
        "delivered_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"
    WHERE "status"      = 'Complete'
      AND "delivered_at" IS NOT NULL
      AND TO_TIMESTAMP("delivered_at"/1000000) < '2022-01-01'     -- micro-seconds → seconds
), 

items_with_products AS (        -- 2. attach product info (category & cost)
    SELECT 
        p."category"                                        AS "product_category",
        EXTRACT(year  FROM TO_TIMESTAMP(o."delivered_at"/1000000))  AS "year",
        EXTRACT(month FROM TO_TIMESTAMP(o."delivered_at"/1000000))  AS "month",
        o."order_id",
        o."sale_price",
        p."cost"
    FROM order_items_filtered  o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"  p
      ON o."product_id" = p."id"
), 

monthly_base AS (               -- 3. monthly aggregates per category
    SELECT
        "product_category",
        "year",
        "month",
        SUM("sale_price")                          AS "total_revenue",
        COUNT(DISTINCT "order_id")                 AS "total_orders",
        SUM("cost")                                AS "total_cost",
        SUM("sale_price") - SUM("cost")            AS "total_profit"
    FROM items_with_products
    GROUP BY 
        "product_category",
        "year",
        "month"
), 

monthly_metrics AS (            -- 4. add derived metrics
    SELECT
        mb.*,
        CASE WHEN mb."total_cost" = 0 THEN NULL 
             ELSE (mb."total_profit" / mb."total_cost") END      AS "profit_to_cost_ratio"
    FROM monthly_base mb
), 

with_growth AS (                -- 5. MoM % growth for revenue & orders
    SELECT
        m.*,
        ROUND(
            100 * (m."total_revenue" 
                    - LAG(m."total_revenue") OVER (PARTITION BY m."product_category" 
                                                    ORDER BY m."year", m."month"))
            / NULLIF(LAG(m."total_revenue") OVER (PARTITION BY m."product_category" 
                                                  ORDER BY m."year", m."month"), 0)
        , 4)                                                        AS "revenue_mom_growth_pct",
        ROUND(
            100 * (m."total_orders" 
                    - LAG(m."total_orders")  OVER (PARTITION BY m."product_category" 
                                                    ORDER BY m."year", m."month"))
            / NULLIF(LAG(m."total_orders")  OVER (PARTITION BY m."product_category" 
                                                  ORDER BY m."year", m."month"), 0)
        , 4)                                                        AS "orders_mom_growth_pct"
    FROM monthly_metrics m
)

-- 6. final ordered result
SELECT
    "product_category",
    "year",
    "month",
    CONCAT("year", '-', LPAD("month", 2, '0'))       AS "year_month",
    ROUND("total_revenue", 4)                        AS "total_revenue",
    "total_orders",
    "revenue_mom_growth_pct",
    "orders_mom_growth_pct",
    ROUND("total_cost",   4)                         AS "total_cost",
    ROUND("total_profit", 4)                         AS "total_profit",
    ROUND("profit_to_cost_ratio", 4)                 AS "profit_to_cost_ratio"
FROM with_growth
ORDER BY 
    "product_category",
    "year",
    "month";