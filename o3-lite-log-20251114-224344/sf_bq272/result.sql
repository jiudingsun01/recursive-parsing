WITH month_product_profit AS (
    /* 1.  Revenue, cost, and profit per product per month (valid, non-cancelled / non-returned sales) */
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)
        )                                     AS "month_start",
        p."name"                              AS "product_name",
        SUM(oi."sale_price")                  AS "total_revenue",
        SUM(ii."cost")                        AS "total_cost",
        SUM(oi."sale_price") - SUM(ii."cost") AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS     oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS          o
         ON oi."order_id" = o."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.INVENTORY_ITEMS ii
         ON oi."inventory_item_id" = ii."id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS        p
         ON oi."product_id" = p."id"
    WHERE o."status"      NOT IN ('Cancelled', 'Returned')        -- exclude cancelled/returned orders
      AND oi."status"     NOT IN ('Cancelled', 'Returned')        -- exclude cancelled/returned items
      AND oi."returned_at" IS NULL                                -- ensure item not returned
      AND DATE_TRUNC(
              'month',
              TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)
          ) BETWEEN '2019-01-01' AND '2022-08-01'
    GROUP BY
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)),
        p."name"
),
ranked_products AS (
    /* 2. Rank products by profit within each month */
    SELECT
        "month_start",
        "product_name",
        "profit",
        ROW_NUMBER() OVER (PARTITION BY "month_start"
                           ORDER BY "profit" DESC) AS "rk"
    FROM month_product_profit
)
-- 3. Select top-3 most profitable products for each month
SELECT
    TO_CHAR("month_start", 'YYYY-MM') AS "year_month",
    "product_name",
    ROUND("profit", 4)                AS "profit"
FROM ranked_products
WHERE "rk" <= 3
ORDER BY
    "year_month",
    "rk";