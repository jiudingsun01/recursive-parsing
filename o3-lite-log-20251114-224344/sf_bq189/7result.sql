WITH base AS (   /* 1. Monthly aggregates for completed order items */
    SELECT
        p."category"                                            AS CATEGORY,
        DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1e6)) AS MONTH_START,
        COUNT(DISTINCT oi."order_id")                           AS ORDERS,
        SUM(oi."sale_price")                                    AS REVENUE
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
      ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
    GROUP BY
        p."category",
        DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1e6))
),

month_over_month AS (   /* 2. Compute MoM growth for orders & revenue */
    SELECT
        CATEGORY,
        MONTH_START,
        ORDERS,
        REVENUE,
        LAG(ORDERS)  OVER (PARTITION BY CATEGORY ORDER BY MONTH_START)  AS PREV_ORDERS,
        LAG(REVENUE) OVER (PARTITION BY CATEGORY ORDER BY MONTH_START)  AS PREV_REVENUE
    FROM base
),

growth_rates AS (       /* 3. Percentage growth rates */
    SELECT
        CATEGORY,
        MONTH_START,
        CASE WHEN PREV_ORDERS  > 0 THEN (ORDERS  - PREV_ORDERS ) / PREV_ORDERS  END AS ORDER_GROWTH_RATE,
        CASE WHEN PREV_REVENUE > 0 THEN (REVENUE - PREV_REVENUE) / PREV_REVENUE END AS REVENUE_GROWTH_RATE
    FROM month_over_month
),

avg_order_growth AS (   /* 4. Average monthly order-count growth per category */
    SELECT
        CATEGORY,
        AVG(ORDER_GROWTH_RATE) AS AVG_ORDER_GROWTH_RATE
    FROM growth_rates
    GROUP BY CATEGORY
),

top_category AS (       /* 5. Category with the highest average order growth */
    SELECT
        CATEGORY,
        AVG_ORDER_GROWTH_RATE
    FROM avg_order_growth
    ORDER BY AVG_ORDER_GROWTH_RATE DESC
    LIMIT 1
),

avg_revenue_growth AS ( /* 6. Average monthly revenue growth for that category */
    SELECT
        g.CATEGORY,
        AVG(g.REVENUE_GROWTH_RATE) AS AVG_REVENUE_GROWTH_RATE
    FROM growth_rates g
    JOIN top_category t
      ON g.CATEGORY = t.CATEGORY
    GROUP BY g.CATEGORY
)

/* 7. Final result */
SELECT
    t.CATEGORY                                        AS PRODUCT_CATEGORY,
    ROUND(t.AVG_ORDER_GROWTH_RATE,   4)               AS AVG_MONTHLY_ORDER_GROWTH_RATE,
    ROUND(r.AVG_REVENUE_GROWTH_RATE, 4)               AS AVG_MONTHLY_REVENUE_GROWTH_RATE
FROM top_category       t
JOIN avg_revenue_growth r
  ON t.CATEGORY = r.CATEGORY;