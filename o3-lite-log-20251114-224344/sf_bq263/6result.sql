WITH order_data AS (
    SELECT
        OI."order_id"                                            AS order_id,
        TO_DATE(TO_TIMESTAMP_NTZ(O."created_at" / 1000000))      AS order_date,
        OI."sale_price"                                          AS sale_price,
        P."cost"                                                 AS product_cost
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS   AS OI
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS        AS O
         ON OI."order_id" = O."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS      AS P
         ON OI."product_id" = P."id"
    WHERE O."status" = 'Complete'
      AND TO_DATE(TO_TIMESTAMP_NTZ(O."created_at" / 1000000))
          BETWEEN '2023-01-01' AND '2023-12-31'
      AND P."category" = 'Sleep & Lounge'
)

SELECT
    TO_CHAR(DATE_TRUNC('month', order_date), 'YYYY-MM')           AS "month",
    COUNT(DISTINCT order_id)                                      AS "complete_orders",
    ROUND(SUM(sale_price), 4)                                     AS "total_sales",
    ROUND(SUM(product_cost), 4)                                   AS "total_cost",
    ROUND(SUM(sale_price) - SUM(product_cost), 4)                 AS "total_profit",
    ROUND(
        (SUM(sale_price) - SUM(product_cost))
        / NULLIF(SUM(product_cost), 0), 
        4
    )                                                             AS "profit_to_cost_ratio"
FROM order_data
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY DATE_TRUNC('month', order_date);