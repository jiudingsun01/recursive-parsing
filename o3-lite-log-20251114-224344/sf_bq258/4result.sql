/* Monthly report for each product category
   – only orders with status = 'Complete' and delivered before 2022-01-01 */

WITH completed_items AS (      -- 1) isolate relevant order-items
    SELECT
        p."category"                                                    AS product_category ,
        TO_DATE( TO_TIMESTAMP_NTZ( o."delivered_at" / 1000000 ) )        AS delivered_date ,
        o."order_id"                                                    AS ORDER_ID ,
        oi."sale_price"                                                 AS sale_price ,
        p."cost"                                                        AS unit_cost
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS      o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
            ON o."order_id" = oi."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS    p
            ON p."id" = oi."product_id"
    WHERE o."status" = 'Complete'
      AND o."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP_NTZ( o."delivered_at" / 1000000 ) < DATE '2022-01-01'
),

month_agg AS (                -- 2) aggregate per category & month
    SELECT
        product_category ,
        DATE_TRUNC( 'month', delivered_date )                           AS month_start ,
        SUM( sale_price )                                               AS total_revenue ,
        COUNT( DISTINCT ORDER_ID )                                      AS total_orders ,
        SUM( unit_cost )                                                AS total_cost
    FROM completed_items
    GROUP BY
        product_category ,
        DATE_TRUNC( 'month', delivered_date )
),

final AS (                     -- 3) add MoM growth & profit metrics
    SELECT
        product_category ,
        TO_CHAR( month_start , 'YYYY-MM' )                              AS year_month ,
        ROUND( total_revenue , 4 )                                       AS total_revenue ,
        ROUND( 100 * ( total_revenue
                       - LAG( total_revenue ) OVER ( PARTITION BY product_category
                                                     ORDER BY month_start ) )
               / NULLIF( LAG( total_revenue ) OVER ( PARTITION BY product_category
                                                      ORDER BY month_start ) , 0 ) , 4 )
                                                                        AS revenue_mom_pct ,
        total_orders ,
        ROUND( 100 * ( total_orders
                       - LAG( total_orders ) OVER ( PARTITION BY product_category
                                                     ORDER BY month_start ) )
               / NULLIF( LAG( total_orders ) OVER ( PARTITION BY product_category
                                                      ORDER BY month_start ) , 0 ) , 4 )
                                                                        AS orders_mom_pct ,
        ROUND( total_cost , 4 )                                          AS total_cost ,
        ROUND( total_revenue - total_cost , 4 )                          AS total_profit ,
        ROUND( ( total_revenue - total_cost ) / NULLIF( total_cost , 0 ) , 4 )
                                                                        AS profit_to_cost_ratio
    FROM month_agg
)

SELECT *
FROM final
ORDER BY
      product_category ,
      year_month;