WITH monthly_product_profit AS (
    /* 1. Aggregate cost and profit per product for each month (include all statuses) */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000))      AS month_start,
        oi."product_id"                                                      AS product_id,
        SUM(ii."cost")                                                       AS total_cost,
        SUM(oi."sale_price" - ii."cost")                                     AS total_profit
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"      oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"  ii
          ON oi."inventory_item_id" = ii."id"
    WHERE TO_TIMESTAMP_NTZ(oi."created_at" / 1000000) < '2024-01-01'
    GROUP BY
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)),
        oi."product_id"
),
ranked_products AS (
    /* 2. Rank products within each month by total profit */
    SELECT
        month_start,
        product_id,
        total_cost,
        total_profit,
        ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY total_profit DESC) AS rn
    FROM monthly_product_profit
)
SELECT
    TO_VARCHAR(r.month_start, 'YYYY-MM')        AS "month",
    p."name"                                    AS "product_name",
    ROUND(r.total_cost , 4)                     AS "total_cost",
    ROUND(r.total_profit, 4)                    AS "total_profit"
FROM ranked_products r
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON r.product_id = p."id"
WHERE r.rn = 1
ORDER BY r.month_start;