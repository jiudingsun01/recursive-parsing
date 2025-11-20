WITH item_sales AS (
    /* 1.  Aggregate monthly item–level sales for completed orders                 */
    SELECT
        TRUNC(TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000), 'MONTH')  AS sales_month,
        "p"."name"                                                    AS product_name,
        "p"."brand"                                                   AS brand,
        "p"."category"                                                AS category,
        COUNT(*)                                                      AS total_sales,          -- volume
        SUM("oi"."sale_price")                                        AS total_revenue         -- value
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS   AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS        AS "o"
         ON "oi"."order_id" = "o"."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS      AS "p"
         ON "oi"."product_id" = "p"."id"
    WHERE "o"."status" = 'Complete'                              -- only completed orders
      AND "p"."brand" IS NOT NULL                                -- exclude un-branded items
      AND TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000) < '2024-07-01'  -- months prior to Jul-2024
    GROUP BY
        sales_month, product_name, brand, category
), ranked AS (
    /* 2.  Rank products within each month by volume, then revenue                */
    SELECT
        sales_month,
        product_name,
        brand,
        category,
        total_sales,
        ROUND(total_revenue, 2)           AS total_revenue,          -- round for reporting
        'Complete'                        AS order_status,
        ROW_NUMBER() OVER (
            PARTITION BY sales_month
            ORDER BY total_sales DESC, total_revenue DESC
        ) AS rn
    FROM item_sales
)
SELECT
    TO_CHAR(sales_month, 'YYYY-MM')  AS month,
    product_name,
    brand,
    category,
    total_sales,
    total_revenue,
    order_status
FROM ranked
WHERE rn = 1                                  -- top performer per month
ORDER BY sales_month;