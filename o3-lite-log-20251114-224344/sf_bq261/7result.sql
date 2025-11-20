WITH order_items_with_month AS (
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)
        )                                   AS order_month,
        oi."product_id"                     AS product_id,
        p."name"                            AS product_name,
        p."cost"                            AS product_cost,
        oi."sale_price"                     AS sale_price
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE DATE_TRUNC(
              'month',
              TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)
          ) < DATE '2024-01-01'             -- only months before Jan-2024
), monthly_product_profit AS (
    SELECT
        order_month,
        product_id,
        product_name,
        SUM(product_cost)                   AS total_cost,
        SUM(sale_price - product_cost)      AS total_profit
    FROM order_items_with_month
    GROUP BY
        order_month,
        product_id,
        product_name
), ranked AS (
    SELECT
        order_month,
        product_id,
        product_name,
        total_cost,
        total_profit,
        ROW_NUMBER() OVER (
            PARTITION BY order_month
            ORDER BY total_profit DESC
        ) AS rn
    FROM monthly_product_profit
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM')         AS month,
    product_id,
    product_name,
    ROUND(total_cost , 4)                   AS total_cost,
    ROUND(total_profit , 4)                 AS total_profit
FROM ranked
WHERE rn = 1
ORDER BY order_month;