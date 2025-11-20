WITH monthly_metrics AS (   -- 1.  Monthly order & revenue per product category
    SELECT
        p."category"                                                     AS "category",
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ(oi."created_at" / 1000000))          AS "order_month",
        COUNT(DISTINCT oi."order_id")                                    AS "orders",
        SUM(oi."sale_price")                                             AS "revenue"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
    GROUP BY
        p."category",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000))
),

lag_metrics AS (            -- 2.  Bring previous-month values
    SELECT
        "category",
        "order_month",
        "orders",
        "revenue",
        LAG("orders")  OVER (PARTITION BY "category" ORDER BY "order_month") AS "prev_orders",
        LAG("revenue") OVER (PARTITION BY "category" ORDER BY "order_month") AS "prev_revenue"
    FROM monthly_metrics
),

growth_rates AS (           -- 3.  Percentage growth month-to-month
    SELECT
        "category",
        "order_month",
        CASE
            WHEN "prev_orders" IS NULL OR "prev_orders" = 0 THEN NULL
            ELSE ("orders" - "prev_orders") / "prev_orders"
        END AS "orders_growth_rate",
        CASE
            WHEN "prev_revenue" IS NULL OR "prev_revenue" = 0 THEN NULL
            ELSE ("revenue" - "prev_revenue") / "prev_revenue"
        END AS "revenue_growth_rate"
    FROM lag_metrics
),

avg_order_growth AS (       -- 4.  Average monthly order-growth per category
    SELECT
        "category",
        AVG("orders_growth_rate") AS "avg_orders_growth_rate"
    FROM growth_rates
    GROUP BY "category"
),

top_category AS (           -- 5.  Category with the highest average order growth
    SELECT
        "category",
        "avg_orders_growth_rate"
    FROM avg_order_growth
    QUALIFY "avg_orders_growth_rate" = MAX("avg_orders_growth_rate") OVER ()
),

final_result AS (           -- 6.  Average monthly revenue growth for that category
    SELECT
        g."category",
        t."avg_orders_growth_rate",
        AVG(g."revenue_growth_rate") AS "avg_revenue_growth_rate"
    FROM growth_rates g
    JOIN top_category t
      ON g."category" = t."category"
    GROUP BY
        g."category",
        t."avg_orders_growth_rate"
)

SELECT
    "category",
    ROUND("avg_orders_growth_rate",   4) AS "avg_monthly_order_growth_rate",
    ROUND("avg_revenue_growth_rate",  4) AS "avg_monthly_revenue_growth_rate"
FROM final_result;