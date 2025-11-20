/* Monthly sales, revenue, and profit (July–December 2019) with MoM growth vs. June 2019 */
WITH order_item_monthly AS (
    /* 1. Aggregate order-item data by month and product category for Jun-Dec 2019 */
    SELECT
        TO_CHAR(DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)), 'YYYY-MM') AS "month",
        p."category"                                                                        AS "product_category",
        COUNT(DISTINCT oi."order_id")                                                       AS "total_orders",
        ROUND(SUM(COALESCE(oi."sale_price", 0)), 2)                                         AS "total_revenue",
        ROUND(SUM(COALESCE(oi."sale_price", 0) - COALESCE(p."cost", 0)), 2)                 AS "total_profit"
    FROM   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
    JOIN   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
           ON oi."product_id" = p."id"
    WHERE  DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000))
           BETWEEN '2019-06-01' AND '2019-12-01'
    GROUP BY 1, 2
),
june_baseline AS (
    /* 2. June 2019 baseline for growth calculations */
    SELECT
        "product_category",
        "total_orders"  AS "base_orders",
        "total_revenue" AS "base_revenue",
        "total_profit"  AS "base_profit"
    FROM   order_item_monthly
    WHERE  "month" = '2019-06'
)
/* 3. July–December figures with growth rates vs. June */
SELECT
    om."month",
    om."product_category",
    om."total_orders",
    om."total_revenue",
    om."total_profit",
    ROUND(
        (om."total_orders"  - COALESCE(jb."base_orders", 0))
        / NULLIF(jb."base_orders", 0) * 100, 4
    ) AS "orders_growth_pct_vs_June",
    ROUND(
        (om."total_revenue" - COALESCE(jb."base_revenue", 0))
        / NULLIF(jb."base_revenue", 0) * 100, 4
    ) AS "revenue_growth_pct_vs_June",
    ROUND(
        (om."total_profit"  - COALESCE(jb."base_profit", 0))
        / NULLIF(jb."base_profit", 0) * 100, 4
    ) AS "profit_growth_pct_vs_June"
FROM   order_item_monthly om
LEFT JOIN june_baseline jb
       ON om."product_category" = jb."product_category"
WHERE  om."month" <> '2019-06'
ORDER BY om."month", om."product_category";