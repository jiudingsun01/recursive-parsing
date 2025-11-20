WITH monthly_product_profit AS (
    SELECT
        DATE_TRUNC('MONTH', TO_TIMESTAMP(oi."created_at" / 1e6))                         AS month_start,
        p."name"                                                                         AS product_name,
        SUM(COALESCE(oi."sale_price", 0) - COALESCE(ii."cost", 0))                       AS profit,
        ROW_NUMBER() OVER (
            PARTITION BY DATE_TRUNC('MONTH', TO_TIMESTAMP(oi."created_at" / 1e6))
            ORDER BY SUM(COALESCE(oi."sale_price", 0) - COALESCE(ii."cost", 0)) DESC
        )                                                                                AS rn
    FROM
        THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS      AS oi
        JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS       AS o
             ON oi."order_id" = o."order_id"
        JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.INVENTORY_ITEMS AS ii
             ON oi."inventory_item_id" = ii."id"
        JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     AS p
             ON oi."product_id" = p."id"
    WHERE
          DATE_TRUNC('MONTH', TO_TIMESTAMP(oi."created_at" / 1e6)) 
              BETWEEN '2019-01-01' AND '2022-08-01'
      -- Exclude cancelled or returned items/orders
      AND UPPER(COALESCE(oi."status", '')) NOT IN ('CANCELLED', 'RETURNED')
      AND UPPER(COALESCE(o."status", ''))  <> 'CANCELLED'
      AND oi."returned_at" IS NULL
      AND o."returned_at"  IS NULL
    GROUP BY
        month_start,
        product_name
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM')  AS month,
    product_name,
    ROUND(profit, 4)                 AS profit
FROM
    monthly_product_profit
WHERE
    rn <= 3                -- top 3 products per month
ORDER BY
    month_start,
    rn;