WITH monthly_metrics AS (   -- 1.  Aggregate 2019-06 to 2019-12 data
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("O"."created_at" / 1000000))          AS month_start,
        TO_CHAR(DATE_TRUNC('month', TO_TIMESTAMP_NTZ("O"."created_at" / 1000000)), 'YYYY-MM')
                                                                                  AS month,
        "P"."category"                                                            AS product_category,
        COUNT(DISTINCT "O"."order_id")                                            AS total_orders,
        SUM("OI"."sale_price")                                                    AS total_revenue,
        SUM("OI"."sale_price" - "P"."cost")                                       AS total_profit
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"            AS "OI"
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDERS"                AS "O"
          ON "OI"."order_id" = "O"."order_id"
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"              AS "P"
          ON "OI"."product_id" = "P"."id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_NTZ("O"."created_at" / 1000000))
              BETWEEN '2019-06-01'::DATE AND '2019-12-01'::DATE
    GROUP BY month_start, month, product_category
),
growth AS (              -- 2.  Calculate MoM growth using LAG (June serves as first base)
    SELECT
        month,
        product_category,
        total_orders,
        total_revenue,
        total_profit,
        ROUND( (total_orders  - LAG(total_orders)  OVER (PARTITION BY product_category ORDER BY month_start))
               / NULLIF(LAG(total_orders)  OVER (PARTITION BY product_category ORDER BY month_start),0)
             , 4)                                                                AS orders_mom_growth,
        ROUND( (total_revenue - LAG(total_revenue) OVER (PARTITION BY product_category ORDER BY month_start))
               / NULLIF(LAG(total_revenue) OVER (PARTITION BY product_category ORDER BY month_start),0)
             , 4)                                                                AS revenue_mom_growth,
        ROUND( (total_profit  - LAG(total_profit)  OVER (PARTITION BY product_category ORDER BY month_start))
               / NULLIF(LAG(total_profit)  OVER (PARTITION BY product_category ORDER BY month_start),0)
             , 4)                                                                AS profit_mom_growth
    FROM monthly_metrics
)
SELECT
    month,
    product_category,
    total_orders,
    total_revenue,
    total_profit,
    orders_mom_growth,
    revenue_mom_growth,
    profit_mom_growth
FROM growth
WHERE month <> '2019-06'          -- 3.  Exclude June from final output but keep it for growth calc
ORDER BY month, product_category;