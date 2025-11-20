WITH completed_order_items AS (   -- keep only completed order items
    SELECT
        oi."order_id",
        oi."product_id",
        oi."sale_price",
        DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1000000)) AS order_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    WHERE oi."status" = 'Complete'
),
items_with_category AS (         -- attach product category
    SELECT
        coi."order_id",
        p."category",
        coi."sale_price",
        coi.order_month
    FROM completed_order_items  coi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
          ON p."id" = coi."product_id"
),
monthly_stats AS (               -- monthly orders & revenue per category
    SELECT
        "category",
        order_month,
        COUNT(DISTINCT "order_id")                AS monthly_orders,
        SUM("sale_price")                         AS monthly_revenue
    FROM items_with_category
    GROUP BY "category", order_month
),
monthly_with_lag AS (            -- add previous-month values
    SELECT
        "category",
        order_month,
        monthly_orders,
        monthly_revenue,
        LAG(monthly_orders)  OVER (PARTITION BY "category" ORDER BY order_month) AS prev_orders,
        LAG(monthly_revenue) OVER (PARTITION BY "category" ORDER BY order_month) AS prev_revenue
    FROM monthly_stats
),
growth_rates AS (                -- percentage changes
    SELECT
        "category",
        order_month,
        CASE WHEN prev_orders  > 0 THEN (monthly_orders  - prev_orders ) / prev_orders  * 100 END AS order_growth_pct,
        CASE WHEN prev_revenue > 0 THEN (monthly_revenue - prev_revenue) / prev_revenue * 100 END AS revenue_growth_pct
    FROM monthly_with_lag
),
avg_order_growth AS (            -- average monthly order-growth % for each category
    SELECT
        "category",
        AVG(order_growth_pct) AS avg_monthly_order_growth_pct
    FROM growth_rates
    WHERE order_growth_pct IS NOT NULL
    GROUP BY "category"
),
top_category AS (                -- pick category with highest avg order growth
    SELECT
        "category",
        avg_monthly_order_growth_pct
    FROM avg_order_growth
    ORDER BY avg_monthly_order_growth_pct DESC
    LIMIT 1
),
avg_revenue_growth AS (          -- average revenue-growth % for that category
    SELECT
        g."category",
        AVG(g.revenue_growth_pct) AS avg_monthly_revenue_growth_pct
    FROM growth_rates g
    JOIN top_category t
      ON t."category" = g."category"
    WHERE g.revenue_growth_pct IS NOT NULL
    GROUP BY g."category"
)
SELECT
    t."category",
    ROUND(t.avg_monthly_order_growth_pct, 4)   AS avg_monthly_order_growth_pct,
    ROUND(r.avg_monthly_revenue_growth_pct, 4) AS avg_monthly_revenue_growth_pct
FROM top_category       t
JOIN avg_revenue_growth r
  ON r."category" = t."category";