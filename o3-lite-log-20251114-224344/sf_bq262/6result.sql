WITH order_items_enriched AS (
    /*--------------------------------------------------------------------
      Join order_items to orders, products and inventory_items to get
      - order creation month
      - product category
      - revenue (sale_price)
      - cost (from inventory_items; fall back to 0 if missing)
      ------------------------------------------------------------------*/
    SELECT
        oi."order_id",
        p."category"                                 AS product_category,
        DATE_TRUNC('month',
                   TO_TIMESTAMP_LTZ(o."created_at"/1000000))  AS order_month,
        oi."sale_price"                              AS revenue,
        COALESCE(oi."sale_price" - ii."cost", 0)     AS profit
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"           oi
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDERS"                o
         ON o."order_id" = oi."order_id"
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"              p
         ON p."id" = oi."product_id"
    LEFT JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."INVENTORY_ITEMS"  ii
         ON ii."id" = oi."inventory_item_id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_LTZ(o."created_at"/1000000))
              BETWEEN DATE('2019-06-01') AND DATE('2019-12-31')
),
/* Aggregate monthly metrics per product category */
monthly_metrics AS (
    SELECT
        order_month,
        TO_CHAR(order_month, 'YYYY-MM')                    AS month,
        product_category                                   AS category,
        COUNT(DISTINCT "order_id")                         AS total_orders,
        SUM(revenue)                                       AS total_revenue,
        SUM(profit)                                        AS total_profit
    FROM order_items_enriched
    GROUP BY order_month, product_category
),
/* Calculate month-over-month (MoM) growth rates */
metrics_with_growth AS (
    SELECT
        month,
        category,
        total_orders,
        ROUND(total_revenue, 4)                            AS total_revenue,
        ROUND(total_profit , 4)                            AS total_profit,
        /* MoM Growth calculations; NULL where prior month not available
           (June acts as baseline, but is excluded from final output) */
        ROUND(
            (total_orders - LAG(total_orders) OVER (PARTITION BY category ORDER BY order_month))
            / NULLIF(LAG(total_orders) OVER (PARTITION BY category ORDER BY order_month), 0)
        , 4)                                               AS orders_mom_growth,
        ROUND(
            (total_revenue - LAG(total_revenue) OVER (PARTITION BY category ORDER BY order_month))
            / NULLIF(LAG(total_revenue) OVER (PARTITION BY category ORDER BY order_month), 0)
        , 4)                                               AS revenue_mom_growth,
        ROUND(
            (total_profit - LAG(total_profit) OVER (PARTITION BY category ORDER BY order_month))
            / NULLIF(LAG(total_profit) OVER (PARTITION BY category ORDER BY order_month), 0)
        , 4)                                               AS profit_mom_growth
    FROM monthly_metrics
)
/* Final result: July–December 2019, sorted by month then category */
SELECT
    month,
    category,
    total_orders,
    total_revenue,
    total_profit,
    orders_mom_growth,
    revenue_mom_growth,
    profit_mom_growth
FROM metrics_with_growth
WHERE month >= '2019-07'
ORDER BY month, category;