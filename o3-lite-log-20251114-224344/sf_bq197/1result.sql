WITH order_items_filtered AS (
    SELECT 
        oi."product_id",
        oi."sale_price",
        oi."created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    WHERE oi."status" = 'Complete'
), 
products_filtered AS (
    SELECT 
        p."id",
        p."name",
        p."brand",
        p."category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
    WHERE p."brand" IS NOT NULL
), 
sales_by_month_product AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1000000))         AS month_start,
        p."name"                                                             AS product_name,
        p."brand"                                                            AS brand,
        p."category"                                                         AS category,
        COUNT(*)                                                             AS total_sales,
        SUM(oi."sale_price")                                                 AS total_revenue
    FROM order_items_filtered oi
    JOIN products_filtered  p   ON p."id" = oi."product_id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1000000)) 
          < DATE '2024-07-01'         -- only months prior to July 2024
    GROUP BY 1,2,3,4
), 
ranked_products AS (
    SELECT
        sbmp.*,
        ROW_NUMBER() OVER (
            PARTITION BY month_start 
            ORDER BY total_sales DESC, total_revenue DESC
        ) AS rn
    FROM sales_by_month_product sbmp
)

SELECT
    TO_CHAR(month_start, 'YYYY-MM')         AS "month",
    product_name                            AS "product_name",
    brand                                   AS "brand",
    category                                AS "category",
    total_sales                             AS "total_sales",
    ROUND(total_revenue, 2)                 AS "total_revenue",
    'Complete'                              AS "order_status"
FROM ranked_products
WHERE rn = 1
ORDER BY month_start;