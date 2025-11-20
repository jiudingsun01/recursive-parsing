WITH completed_items AS (   -- 1. completed order-items only
    SELECT 
        "order_id",
        "product_id",
        "sale_price",
        "created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"
    WHERE "status" = 'Complete'
),

items_with_category AS (   -- 2. attach product category & month
    SELECT 
        ci."order_id",
        p."category"                                                            AS category,
        ci."sale_price",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(ci."created_at" / 1000000))        AS month_start
    FROM completed_items  ci
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON p."id" = ci."product_id"
),

monthly_stats AS (         -- 3. monthly aggregates per category
    SELECT
        category,
        month_start,
        COUNT(DISTINCT "order_id") AS orders_cnt,
        SUM("sale_price")          AS revenue_amt
    FROM items_with_category
    GROUP BY category, month_start
),

monthly_with_lag AS (      -- 4. add previous-month metrics
    SELECT
        category,
        month_start,
        orders_cnt,
        revenue_amt,
        LAG(orders_cnt)  OVER (PARTITION BY category ORDER BY month_start) AS prev_orders_cnt,
        LAG(revenue_amt) OVER (PARTITION BY category ORDER BY month_start) AS prev_revenue_amt
    FROM monthly_stats
),

growth_rates AS (          -- 5. compute month-over-month % growth
    SELECT
        category,
        month_start,
        CASE 
            WHEN prev_orders_cnt IS NOT NULL AND prev_orders_cnt <> 0 
            THEN (orders_cnt - prev_orders_cnt) * 100.0 / prev_orders_cnt 
        END AS orders_grow_pct,
        CASE 
            WHEN prev_revenue_amt IS NOT NULL AND prev_revenue_amt <> 0 
            THEN (revenue_amt - prev_revenue_amt) * 100.0 / prev_revenue_amt 
        END AS revenue_grow_pct
    FROM monthly_with_lag
),

avg_order_growth AS (      -- 6. average order growth per category
    SELECT
        category,
        AVG(orders_grow_pct) AS avg_orders_grow_pct
    FROM growth_rates
    GROUP BY category
),

top_category AS (          -- 7. identify top category by avg order growth
    SELECT category, avg_orders_grow_pct
    FROM   avg_order_growth
    ORDER  BY avg_orders_grow_pct DESC
    LIMIT  1
),

top_cat_revenue_growth AS ( -- 8. average revenue growth for top category
    SELECT
        g.category,
        t.avg_orders_grow_pct,
        AVG(g.revenue_grow_pct) AS avg_revenue_grow_pct
    FROM growth_rates g
    JOIN top_category t
      ON g.category = t.category
    GROUP BY g.category, t.avg_orders_grow_pct
)

-- 9. final output
SELECT
    category                                AS "product_category_with_highest_order_growth",
    ROUND(avg_orders_grow_pct , 4)          AS "avg_monthly_order_growth_pct",
    ROUND(avg_revenue_grow_pct, 4)          AS "avg_monthly_revenue_growth_pct"
FROM top_cat_revenue_growth;