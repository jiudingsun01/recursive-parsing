WITH completed_items AS (   /* 1. completed order-items with category & month */
    SELECT
        oi."order_id"  AS ORDER_ID,
        oi."sale_price" AS SALE_PRICE,
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1e6)) AS MONTH_START,
        p."category"   AS PRODUCT_CATEGORY
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      p
          ON p."id" = oi."product_id"
    WHERE oi."status" = 'Complete'
),
orders_revenue_monthly AS (   /* 2. monthly unique-orders count & revenue per category */
    SELECT
        PRODUCT_CATEGORY,
        MONTH_START,
        COUNT(DISTINCT ORDER_ID)        AS ORDERS_CNT,
        SUM(SALE_PRICE)                 AS REVENUE
    FROM completed_items
    GROUP BY PRODUCT_CATEGORY, MONTH_START
),
orders_rev_with_lag AS (      /* 3. add previous month metrics */
    SELECT
        PRODUCT_CATEGORY,
        MONTH_START,
        ORDERS_CNT,
        REVENUE,
        LAG(ORDERS_CNT) OVER (PARTITION BY PRODUCT_CATEGORY ORDER BY MONTH_START)  AS PREV_ORDERS_CNT,
        LAG(REVENUE)    OVER (PARTITION BY PRODUCT_CATEGORY ORDER BY MONTH_START)  AS PREV_REVENUE
    FROM orders_revenue_monthly
),
growth_rates AS (             /* 4. month-over-month % growth */
    SELECT
        PRODUCT_CATEGORY,
        MONTH_START,
        CASE
            WHEN PREV_ORDERS_CNT IS NOT NULL AND PREV_ORDERS_CNT <> 0
                 THEN (ORDERS_CNT - PREV_ORDERS_CNT) / PREV_ORDERS_CNT::FLOAT
        END                                                   AS ORDER_GROWTH_RATE,
        CASE
            WHEN PREV_REVENUE IS NOT NULL AND PREV_REVENUE <> 0
                 THEN (REVENUE - PREV_REVENUE) / PREV_REVENUE::FLOAT
        END                                                   AS REVENUE_GROWTH_RATE
    FROM orders_rev_with_lag
),
avg_order_growth AS (         /* 5. average order growth per category */
    SELECT
        PRODUCT_CATEGORY,
        AVG(ORDER_GROWTH_RATE) AS AVG_ORDER_GROWTH_RATE
    FROM growth_rates
    WHERE ORDER_GROWTH_RATE IS NOT NULL
    GROUP BY PRODUCT_CATEGORY
),
top_category AS (             /* 6. find category with highest avg order growth */
    SELECT
        PRODUCT_CATEGORY,
        AVG_ORDER_GROWTH_RATE,
        RANK() OVER (ORDER BY AVG_ORDER_GROWTH_RATE DESC) AS RNK
    FROM avg_order_growth
)
SELECT
    t.PRODUCT_CATEGORY                                     AS PRODUCT_CATEGORY_WITH_HIGHEST_ORDER_GROWTH,
    ROUND(t.AVG_ORDER_GROWTH_RATE, 4)                      AS AVG_MONTHLY_ORDER_GROWTH_RATE,
    ROUND(
        (SELECT AVG(REVENUE_GROWTH_RATE)
         FROM growth_rates
         WHERE PRODUCT_CATEGORY = t.PRODUCT_CATEGORY
           AND REVENUE_GROWTH_RATE IS NOT NULL), 4)        AS AVG_MONTHLY_REVENUE_GROWTH_RATE
FROM top_category t
WHERE t.RNK = 1;