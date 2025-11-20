WITH item_level AS (
    /*------------------------------------------------------------------
      Bring every order-item (all statuses) together with its
      product category, selling price and unit cost.
      Restrict to orders created between 2019-06-01 and 2019-12-31.
    ------------------------------------------------------------------*/
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(o."created_at" / 1000000))     AS month_start,
        p."category"                                                        AS product_category,
        o."order_id"                                                        AS order_id,
        oi."sale_price"                                                     AS sale_price,
        COALESCE(inv."cost", p."cost", 0)                                   AS cost
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"             o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"         oi  ON oi."order_id" = o."order_id"
    LEFT JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"       p   ON p."id" = oi."product_id"
    LEFT JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" inv ON inv."id" = oi."inventory_item_id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_NTZ(o."created_at" / 1000000))
          BETWEEN '2019-06-01' AND '2019-12-01'
),
monthly_metrics AS (
    /*------------------------------------------------------------------
      Aggregate to monthly level by product category.
    ------------------------------------------------------------------*/
    SELECT
        month_start,
        product_category,
        COUNT(DISTINCT order_id)                           AS total_orders,
        ROUND(SUM(sale_price), 4)                          AS total_revenue,
        ROUND(SUM(sale_price - cost), 4)                   AS total_profit
    FROM item_level
    GROUP BY
        month_start,
        product_category
),
with_growth AS (
    /*------------------------------------------------------------------
      Calculate month-over-month (MoM) growth rates using the previous
      month (June 2019 is the base for July 2019, etc.).
    ------------------------------------------------------------------*/
    SELECT
        month_start,
        TO_CHAR(month_start, 'YYYY-MM')                                        AS month,
        product_category,
        total_orders,
        total_revenue,
        total_profit,
        ROUND(
            (total_orders - LAG(total_orders) OVER (PARTITION BY product_category ORDER BY month_start))
            / NULLIF(LAG(total_orders) OVER (PARTITION BY product_category ORDER BY month_start), 0)
            * 100, 4)                                                          AS orders_mom_growth_pct,
        ROUND(
            (total_revenue - LAG(total_revenue) OVER (PARTITION BY product_category ORDER BY month_start))
            / NULLIF(LAG(total_revenue) OVER (PARTITION BY product_category ORDER BY month_start), 0)
            * 100, 4)                                                          AS revenue_mom_growth_pct,
        ROUND(
            (total_profit - LAG(total_profit) OVER (PARTITION BY product_category ORDER BY month_start))
            / NULLIF(LAG(total_profit) OVER (PARTITION BY product_category ORDER BY month_start), 0)
            * 100, 4)                                                          AS profit_mom_growth_pct
    FROM monthly_metrics
)
SELECT
    month,
    product_category,
    total_orders,
    total_revenue,
    total_profit,
    orders_mom_growth_pct,
    revenue_mom_growth_pct,
    profit_mom_growth_pct
FROM with_growth
WHERE month <> '2019-06'                      -- omit June from final output
ORDER BY
    month_start,
    product_category;