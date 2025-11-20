WITH base AS (  -- 1.  Filter to completed & delivered order-items before 2022, enrich with product info
    SELECT
        p."category"                                                        AS category ,
        DATE_TRUNC('month',
                   TO_TIMESTAMP( oi."delivered_at" / 1000000 ))              AS month_start ,
        oi."order_id"                                                       AS order_id ,
        oi."sale_price"                                                     AS sale_price ,
        p."cost"                                                            AS unit_cost
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"  oi
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND oi."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP( oi."delivered_at" / 1000000 ) < TO_TIMESTAMP('2022-01-01')
), 

monthly AS (      -- 2.  Monthly aggregation by product category
    SELECT
        category ,
        month_start ,
        SUM(sale_price)                            AS total_revenue ,
        COUNT( DISTINCT order_id )                 AS total_orders ,
        SUM(unit_cost)                             AS total_cost
    FROM   base
    GROUP  BY category , month_start
)

-- 3.  Final report with MoM growth, profit, and ratios
SELECT
    category ,
    TO_CHAR(month_start, 'YYYY-MM')                              AS year_month ,
    ROUND(total_revenue , 4)                                     AS total_revenue ,
    total_orders                                                 AS total_orders ,
    ROUND( 100 * ( total_revenue / NULLIF( LAG(total_revenue)
                                           OVER ( PARTITION BY category
                                                   ORDER BY month_start ), 0 ) - 1 )
           , 4 )                                                 AS revenue_mom_growth_pct ,
    ROUND( 100 * ( total_orders :: FLOAT / NULLIF( LAG(total_orders)
                                                   OVER ( PARTITION BY category
                                                           ORDER BY month_start ), 0 ) - 1 )
           , 4 )                                                 AS orders_mom_growth_pct ,
    ROUND(total_cost , 4)                                        AS total_cost ,
    ROUND( total_revenue - total_cost , 4 )                      AS total_profit ,
    ROUND( ( total_revenue - total_cost ) / NULLIF( total_cost , 0 ), 4 )
                                                                AS profit_to_cost_ratio
FROM   monthly
ORDER  BY category , month_start;