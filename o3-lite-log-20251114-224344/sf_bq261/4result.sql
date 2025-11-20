WITH order_item_profit AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("OI"."created_at" / 1000000))                 AS month_start,
        P."id"                                                                            AS product_id,
        P."name"                                                                          AS product_name,
        SUM(P."cost")                                                                     AS total_cost,
        SUM(COALESCE("OI"."sale_price",0) - P."cost")                                     AS total_profit
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  AS OI
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     AS P
      ON OI."product_id" = P."id"
    WHERE TO_TIMESTAMP_NTZ("OI"."created_at" / 1000000) < DATE '2024-01-01'
    GROUP BY
        month_start,
        P."id",
        P."name"
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY total_profit DESC) AS rn
    FROM order_item_profit
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM')      AS "month",
    product_id                           AS "product_id",
    product_name                         AS "product_name",
    ROUND(total_cost, 4)                 AS "total_cost",
    ROUND(total_profit, 4)               AS "total_profit"
FROM ranked
WHERE rn = 1
ORDER BY month_start;