WITH monthly_category_sales AS (
    /* 1. Aggregate June–December 2019 sales metrics per month & product category */
    SELECT
        TO_CHAR(DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at", 6)), 'YYYY-MM') AS "month",
        p."category"                                                                  AS "product_category",
        COUNT(DISTINCT oi."order_id")                                                 AS "total_orders",
        ROUND(SUM(oi."sale_price"), 4)                                                AS "total_revenue",
        ROUND(SUM(oi."sale_price" - COALESCE(ii."cost", 0)), 4)                       AS "total_profit"
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"          oi
    LEFT JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."INVENTORY_ITEMS" ii
           ON oi."inventory_item_id" = ii."id"
    LEFT JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"        p
           ON oi."product_id" = p."id"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ(oi."created_at", 6))
          BETWEEN '2019-06-01' AND '2019-12-31'
    GROUP BY
        TO_CHAR(DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at", 6)), 'YYYY-MM'),
        p."category"
),
with_prev AS (
    /* 2. Add previous-month values for MoM calculations */
    SELECT
        mcs.*,
        LAG(mcs."total_orders")  OVER (PARTITION BY mcs."product_category" ORDER BY mcs."month") AS PREV_ORDERS,
        LAG(mcs."total_revenue") OVER (PARTITION BY mcs."product_category" ORDER BY mcs."month") AS PREV_REVENUE,
        LAG(mcs."total_profit")  OVER (PARTITION BY mcs."product_category" ORDER BY mcs."month") AS PREV_PROFIT
    FROM monthly_category_sales mcs
)
SELECT
    "month",
    "product_category",
    "total_orders",
    "total_revenue",
    "total_profit",
    ROUND( ( "total_orders"  - PREV_ORDERS ) / NULLIF(PREV_ORDERS, 0)  * 100, 4) AS "orders_mom_growth_pct",
    ROUND( ( "total_revenue" - PREV_REVENUE ) / NULLIF(PREV_REVENUE, 0) * 100, 4) AS "revenue_mom_growth_pct",
    ROUND( ( "total_profit"  - PREV_PROFIT )  / NULLIF(PREV_PROFIT, 0)  * 100, 4) AS "profit_mom_growth_pct"
FROM with_prev
WHERE "month" >= '2019-07'      -- omit June 2019 from final output
ORDER BY
    "month",
    "product_category";