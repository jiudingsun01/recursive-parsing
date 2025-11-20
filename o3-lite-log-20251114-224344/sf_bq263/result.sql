WITH order_item_details AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("o"."created_at" / 1000000))     AS month_start,
        "oi"."order_id"                                                  AS order_id,
        "oi"."sale_price"                                                AS sale_price,
        "ii"."cost"                                                      AS cost
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS          AS "oi"
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS         AS "o"
            ON "oi"."order_id" = "o"."order_id"
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS       AS "p"
            ON "oi"."product_id" = "p"."id"
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.INVENTORY_ITEMS AS "ii"
            ON "oi"."inventory_item_id" = "ii"."id"
    WHERE "o"."status" = 'Complete'
      AND "oi"."status" = 'Complete'
      AND "p"."category" = 'Sleep & Lounge'
      AND TO_TIMESTAMP("o"."created_at" / 1000000) 
            BETWEEN '2023-01-01' AND '2023-12-31 23:59:59'
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM')                                     AS "month",
    ROUND(SUM(sale_price), 4)                                           AS "total_sales",
    ROUND(SUM(cost), 4)                                                 AS "total_cost",
    COUNT(DISTINCT order_id)                                            AS "number_of_complete_orders",
    ROUND(SUM(sale_price) - SUM(cost), 4)                               AS "total_profit",
    ROUND( (SUM(sale_price) - SUM(cost)) / NULLIF(SUM(cost), 0), 4)     AS "profit_to_cost_ratio"
FROM order_item_details
GROUP BY month_start
ORDER BY month_start;