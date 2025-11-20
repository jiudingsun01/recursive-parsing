WITH "ORDER_ITEMS_TS" AS (
    SELECT
        oi.*,
        TO_TIMESTAMP(oi."created_at" / 1000000)                               AS "created_ts"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" AS oi
)

SELECT
    TO_CHAR(DATE_TRUNC('month', oit."created_ts"), 'YYYY-MM')                 AS "month",
    ROUND(SUM(oit."sale_price"), 4)                                           AS "total_sales",
    ROUND(SUM(p."cost"), 4)                                                   AS "total_cost",
    COUNT(DISTINCT oit."order_id")                                            AS "complete_orders",
    ROUND(SUM(oit."sale_price") - SUM(p."cost"), 4)                           AS "total_profit",
    ROUND(
        (SUM(oit."sale_price") - SUM(p."cost")) / NULLIF(SUM(p."cost"), 0),
        4
    )                                                                         AS "profit_to_cost_ratio"
FROM "ORDER_ITEMS_TS" AS oit
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"       AS p
  ON oit."product_id" = p."id"
WHERE
      oit."status" = 'Complete'
  AND p."category"  = 'Sleep & Lounge'
  AND YEAR(oit."created_ts") = 2023
GROUP BY
    DATE_TRUNC('month', oit."created_ts")
ORDER BY
    "month";