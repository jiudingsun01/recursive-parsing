WITH order_data AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)) AS order_month,
        oi."sale_price"                                                  AS sale_price,
        p."cost"                                                         AS cost,
        oi."order_id"                                                    AS "order_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND p."category" = 'Sleep & Lounge'
      AND TO_TIMESTAMP_NTZ(oi."created_at" / 1000000) >= '2023-01-01'
      AND TO_TIMESTAMP_NTZ(oi."created_at" / 1000000) <  '2024-01-01'
)

SELECT
    TO_CHAR(order_month, 'YYYY-MM')                                         AS "month",
    ROUND(SUM(sale_price), 4)                                               AS total_sales,
    ROUND(SUM(cost), 4)                                                     AS total_cost,
    COUNT(DISTINCT "order_id")                                              AS complete_orders,
    ROUND(SUM(sale_price) - SUM(cost), 4)                                   AS total_profit,
    ROUND((SUM(sale_price) - SUM(cost)) / NULLIF(SUM(cost), 0), 4)          AS profit_to_cost_ratio
FROM order_data
GROUP BY order_month
ORDER BY order_month;