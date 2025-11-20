WITH completed_orders AS (
    /* 1.  Filter to order–items that belong to
          orders with status = 'Complete'
          and that were delivered before 2022-01-01          */
    SELECT
        oi."order_id",
        oi."product_id",
        oi."sale_price",
        p."category",
        p."cost",
        TO_TIMESTAMP(o."delivered_at"/1000000)        AS delivered_ts          -- micro-seconds → timestamp
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS       o
             ON oi."order_id" = o."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
             ON oi."product_id" = p."id"
    WHERE o."status" = 'Complete'
      AND o."delivered_at" IS NOT NULL
      AND TO_TIMESTAMP(o."delivered_at"/1000000) < '2022-01-01'
),

sales_by_month AS (
    /* 2.  Aggregate per category & month (first day of month) */
    SELECT
        "category",
        DATE_TRUNC('month', delivered_ts)::DATE        AS month_start,
        SUM("sale_price")                              AS total_revenue,
        COUNT(DISTINCT "order_id")                     AS total_orders,
        SUM("cost")                                    AS total_cost
    FROM completed_orders
    GROUP BY
        "category",
        month_start
)

SELECT
    "category",
    month_start,
    total_revenue,
    total_orders,
    ROUND(
        (total_revenue - LAG(total_revenue)
                         OVER (PARTITION BY "category" ORDER BY month_start))
        / NULLIF(LAG(total_revenue)
                         OVER (PARTITION BY "category" ORDER BY month_start),0)
        * 100, 4)                                      AS revenue_mom_pct,
    ROUND(
        (total_orders - LAG(total_orders)
                        OVER (PARTITION BY "category" ORDER BY month_start))
        / NULLIF(LAG(total_orders)
                        OVER (PARTITION BY "category" ORDER BY month_start),0)
        * 100, 4)                                      AS orders_mom_pct,
    total_cost,
    total_revenue - total_cost                         AS total_profit,
    ROUND( (total_revenue - total_cost)
           / NULLIF(total_cost,0) , 4)                 AS profit_to_cost_ratio
FROM sales_by_month
ORDER BY
    "category",
    month_start;