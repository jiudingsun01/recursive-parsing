WITH order_items_cte AS (
    /* 1.  Gather every order-item between 2019-06-01 and 2019-12-31
          – join to Orders for the order date
          – join to Products for the product category & cost                       */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(o."created_at" / 1000000))            AS month,
        p."category"                                                               AS product_category,
        o."order_id"                                                               AS order_id,
        oi."sale_price"                                                            AS sale_price,
        p."cost"                                                                   AS unit_cost
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"             oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"                  o
      ON oi."order_id" = o."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"                p
      ON oi."product_id" = p."id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_NTZ(o."created_at" / 1000000))
          BETWEEN '2019-06-01' AND '2019-12-01'
),
/* 2.  Aggregate monthly results per product category                            */
monthly_category AS (
    SELECT
        month,
        product_category,
        COUNT(DISTINCT order_id)                                  AS total_orders,
        SUM(sale_price)                                           AS total_revenue,
        SUM(sale_price - unit_cost)                               AS total_profit
    FROM order_items_cte
    GROUP BY month, product_category
),
/* 3.  Use June-2019 as the baseline for growth calculations                     */
baseline_june AS (
    SELECT
        product_category,
        total_orders   AS base_orders,
        total_revenue  AS base_revenue,
        total_profit   AS base_profit
    FROM monthly_category
    WHERE month = '2019-06-01'
),
/* 4.  Combine monthly data (July–December) with June baselines to compute MoM
       growth rates relative to June 2019                                        */
report AS (
    SELECT
        mc.month,
        mc.product_category,
        mc.total_orders,
        mc.total_revenue,
        mc.total_profit,
        (mc.total_orders  - bj.base_orders)  / bj.base_orders  AS orders_growth_rate,
        (mc.total_revenue - bj.base_revenue) / bj.base_revenue AS revenue_growth_rate,
        (mc.total_profit  - bj.base_profit)  / bj.base_profit  AS profit_growth_rate
    FROM monthly_category               mc
    LEFT JOIN baseline_june             bj
      ON mc.product_category = bj.product_category
    WHERE mc.month > '2019-06-01'   -- omit June from final output
)
/* 5.  Present the final result                                                  */
SELECT
    TO_CHAR(month, 'YYYY-MM')                       AS "month",
    product_category                                AS "product_category",
    total_orders                                    AS "total_orders",
    ROUND(total_revenue, 4)                         AS "total_revenue",
    ROUND(total_profit, 4)                          AS "total_profit",
    ROUND(orders_growth_rate,   4)                  AS "orders_growth_rate",
    ROUND(revenue_growth_rate,  4)                  AS "revenue_growth_rate",
    ROUND(profit_growth_rate,   4)                  AS "profit_growth_rate"
FROM report
ORDER BY "month", "product_category";