WITH completed_items AS (   /* 1. completed & delivered before 2022 */
    SELECT
        p."category"                                                   AS product_category,
        DATE_TRUNC('month', TO_TIMESTAMP(oi."delivered_at" / 1000000))  AS month_start,
        oi."sale_price"                                                AS sale_price,
        p."cost"                                                       AS product_cost,
        oi."order_id"                                                  AS order_id
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND oi."delivered_at" IS NOT NULL
      AND TO_DATE(TO_TIMESTAMP(oi."delivered_at" / 1000000)) < '2022-01-01'
),
/* 2. aggregate revenue, orders, cost per category-month */
monthly_agg AS (
    SELECT
        product_category,
        month_start,
        SUM(sale_price)                       AS total_revenue,
        COUNT(DISTINCT order_id)              AS total_orders,
        SUM(product_cost)                     AS total_cost
    FROM completed_items
    GROUP BY product_category, month_start
),
/* 3. add profit, ratios and previous-month values */
calc AS (
    SELECT
        product_category,
        month_start,
        total_revenue,
        total_orders,
        total_cost,
        total_revenue - total_cost                                AS total_profit,
        CASE WHEN total_cost = 0 THEN NULL
             ELSE (total_revenue - total_cost) / total_cost END   AS profit_to_cost_ratio,
        LAG(total_revenue) OVER (PARTITION BY product_category
                                 ORDER BY month_start)            AS prev_revenue,
        LAG(total_orders)  OVER (PARTITION BY product_category
                                 ORDER BY month_start)            AS prev_orders
    FROM monthly_agg
)
/* 4. final report with MoM growth */
SELECT
    product_category                                           AS "PRODUCT_CATEGORY",
    TO_CHAR(month_start, 'YYYY')                               AS "YEAR",
    TO_CHAR(month_start, 'MM')                                 AS "MONTH",
    total_revenue                                              AS "TOTAL_REVENUE",
    total_orders                                               AS "TOTAL_ORDERS",
    ROUND( (total_revenue - prev_revenue)
           / NULLIF(prev_revenue, 0) * 100, 4)                 AS "REVENUE_MOM_GROWTH_PCT",
    ROUND( (total_orders - prev_orders)
           / NULLIF(prev_orders, 0) * 100, 4)                  AS "ORDERS_MOM_GROWTH_PCT",
    total_cost                                                 AS "TOTAL_COST",
    total_profit                                               AS "TOTAL_PROFIT",
    ROUND(profit_to_cost_ratio, 4)                             AS "PROFIT_TO_COST_RATIO"
FROM calc
ORDER BY
    product_category,
    month_start;