WITH FILTERED_ORDERS AS (
    /* Orders that are COMPLETE and created within calendar year 2023 */
    SELECT
        "order_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at" / 1000000)) AS "order_month"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" = 'Complete'
      AND TO_TIMESTAMP_NTZ("created_at" / 1000000)
          BETWEEN '2023-01-01 00:00:00' AND '2023-12-31 23:59:59'
),
SLEEP_ITEMS AS (
    /* Order-item lines that belong to the “Sleep & Lounge” category
       and whose own line status is COMPLETE */
    SELECT
        OI."order_id",
        OI."sale_price",
        II."cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS            OI
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.INVENTORY_ITEMS        II
          ON OI."inventory_item_id" = II."id"
    WHERE II."product_category" = 'Sleep & Lounge'
      AND OI."status" = 'Complete'
)
SELECT
    TO_CHAR(FO."order_month", 'YYYY-MM')                      AS "month",
    COUNT(DISTINCT FO."order_id")                             AS "complete_orders",
    ROUND(SUM(SI."sale_price"), 4)                            AS "total_sales",
    ROUND(SUM(SI."cost"), 4)                                  AS "total_cost",
    ROUND(SUM(SI."sale_price") - SUM(SI."cost"), 4)           AS "total_profit",
    ROUND(
        (SUM(SI."sale_price") - SUM(SI."cost"))
        / NULLIF(SUM(SI."cost"), 0), 4
    )                                                         AS "profit_to_cost_ratio"
FROM FILTERED_ORDERS  FO
JOIN SLEEP_ITEMS      SI  ON FO."order_id" = SI."order_id"
GROUP BY FO."order_month"
ORDER BY FO."order_month";