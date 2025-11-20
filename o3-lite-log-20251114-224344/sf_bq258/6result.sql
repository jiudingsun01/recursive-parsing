WITH filtered_orders AS (   /* 1. completed items delivered before 2022-01-01 */
    SELECT
        oi."order_id"                                               AS "order_id",
        oi."product_id"                                             AS "product_id",
        oi."sale_price"                                             AS "sale_price",
        p."category"                                                AS "category",
        p."cost"                                                    AS "product_cost",
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP(oi."delivered_at" / 1000000)
        )                                                           AS "delivery_month"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND oi."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP(oi."delivered_at" / 1000000) < '2022-01-01'
),
monthly_agg AS (            /* 2. aggregate metrics by category & month */
    SELECT
        "category",
        "delivery_month",
        SUM("sale_price")                          AS total_revenue,
        COUNT(DISTINCT "order_id")                 AS total_orders,
        SUM("product_cost")                        AS total_cost
    FROM filtered_orders
    GROUP BY
        "category",
        "delivery_month"
),
with_growth AS (            /* 3. compute MoM growth */
    SELECT
        "category",
        "delivery_month",
        total_revenue,
        total_orders,
        total_cost,
        LAG(total_revenue) OVER (PARTITION BY "category" ORDER BY "delivery_month") AS prev_revenue,
        LAG(total_orders)  OVER (PARTITION BY "category" ORDER BY "delivery_month") AS prev_orders
    FROM monthly_agg
)
SELECT
    "category",
    "delivery_month"                              AS month,
    ROUND(total_revenue, 4)                       AS total_revenue,
    total_orders,
    ROUND( (total_revenue - prev_revenue)
           / NULLIF(prev_revenue, 0) * 100, 4)    AS revenue_mom_growth_pct,
    ROUND( (total_orders  - prev_orders)
           / NULLIF(prev_orders, 0)  * 100, 4)    AS orders_mom_growth_pct,
    ROUND(total_cost, 4)                          AS total_cost,
    ROUND(total_revenue - total_cost, 4)          AS total_profit,
    ROUND( (total_revenue - total_cost)
           / NULLIF(total_cost, 0), 4)            AS profit_to_cost_ratio
FROM with_growth
ORDER BY
    "category",
    month;