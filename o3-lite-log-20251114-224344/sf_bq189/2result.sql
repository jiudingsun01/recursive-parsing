WITH completed_items AS (
    -- Completed order–item rows with product category and time stamp
    SELECT
        oi."order_id",
        oi."sale_price",
        p."category",
        oi."created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
),

monthly_stats AS (
    -- Monthly order count and revenue per category
    SELECT
        "category",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at"/1000000))          AS month_start,
        COUNT(DISTINCT "order_id")                                           AS orders_cnt,
        SUM("sale_price")                                                    AS revenue
    FROM completed_items
    GROUP BY "category", month_start
),

monthly_growth AS (
    -- Add previous-month values
    SELECT
        "category",
        month_start,
        orders_cnt,
        LAG(orders_cnt) OVER (PARTITION BY "category" ORDER BY month_start)  AS prev_orders_cnt,
        revenue,
        LAG(revenue)     OVER (PARTITION BY "category" ORDER BY month_start)  AS prev_revenue
    FROM monthly_stats
),

growth_rates AS (
    -- Compute month-over-month percentage growth
    SELECT
        "category",
        month_start,
        CASE
            WHEN prev_orders_cnt IS NULL OR prev_orders_cnt = 0 THEN NULL
            ELSE (orders_cnt - prev_orders_cnt) / prev_orders_cnt::FLOAT
        END AS orders_growth_pct,
        CASE
            WHEN prev_revenue IS NULL OR prev_revenue = 0 THEN NULL
            ELSE (revenue - prev_revenue) / prev_revenue::FLOAT
        END AS revenue_growth_pct
    FROM monthly_growth
),

avg_order_growth AS (
    -- Average monthly order growth per category
    SELECT
        "category",
        AVG(orders_growth_pct) AS avg_orders_growth
    FROM growth_rates
    GROUP BY "category"
),

top_category AS (
    -- Category with highest average order growth
    SELECT
        "category",
        avg_orders_growth
    FROM avg_order_growth
    QUALIFY ROW_NUMBER() OVER (ORDER BY avg_orders_growth DESC) = 1
),

avg_revenue_growth AS (
    -- Average monthly revenue growth for that top category
    SELECT
        gc."category",
        AVG(gc.revenue_growth_pct) AS avg_revenue_growth
    FROM growth_rates gc
    JOIN top_category tc
          ON gc."category" = tc."category"
    GROUP BY gc."category"
)

SELECT
    tc."category",
    ROUND(tc.avg_orders_growth,   4) AS avg_monthly_order_growth_rate,
    ROUND(ar.avg_revenue_growth,  4) AS avg_monthly_revenue_growth_rate
FROM top_category tc
JOIN avg_revenue_growth ar
      ON tc."category" = ar."category";