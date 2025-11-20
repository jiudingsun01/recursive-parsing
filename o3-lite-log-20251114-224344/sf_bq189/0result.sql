WITH completed_items AS (   -- all order-items that were actually completed
    SELECT
        p."category",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)) AS month,
        oi."order_id",
        oi."sale_price"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE UPPER(oi."status") = 'COMPLETE'
),

monthly_stats AS (          -- distinct-order count and revenue per month & category
    SELECT
        "category",
        month,
        COUNT(DISTINCT "order_id")          AS orders,
        SUM("sale_price")                  AS revenue
    FROM completed_items
    GROUP BY "category", month
),

monthly_with_prev AS (      -- bring previous-month values alongside
    SELECT
        "category",
        month,
        orders,
        revenue,
        LAG(orders)  OVER (PARTITION BY "category" ORDER BY month) AS prev_orders,
        LAG(revenue) OVER (PARTITION BY "category" ORDER BY month) AS prev_revenue
    FROM monthly_stats
),

growth_rates AS (           -- month-over-month % growth for orders & revenue
    SELECT
        "category",
        month,
        CASE 
            WHEN prev_orders  > 0 
            THEN (orders  - prev_orders ) / prev_orders  * 100.0 
        END AS order_growth_pct,
        CASE 
            WHEN prev_revenue > 0 
            THEN (revenue - prev_revenue) / prev_revenue * 100.0 
        END AS revenue_growth_pct
    FROM monthly_with_prev
),

avg_order_growth AS (       -- average monthly order-count growth % per category
    SELECT
        "category",
        AVG(order_growth_pct) AS avg_order_growth_pct
    FROM growth_rates
    GROUP BY "category"
),

top_category AS (           -- category with the highest average order growth %
    SELECT 
        "category",
        avg_order_growth_pct
    FROM avg_order_growth
    ORDER BY avg_order_growth_pct DESC
    LIMIT 1
)

SELECT
    tc."category"                                              AS product_category,
    ROUND(tc.avg_order_growth_pct, 4)                          AS avg_monthly_order_growth_pct,
    ROUND((
            SELECT AVG(gr.revenue_growth_pct)
            FROM   growth_rates gr
            WHERE  gr."category" = tc."category"
         ), 4)                                                 AS avg_monthly_revenue_growth_pct
FROM top_category tc;