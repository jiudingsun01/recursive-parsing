WITH order_items_filtered AS (
    /* 1. Completed order items created before July 2024 */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("created_at" / 1000000)) AS month_dt,
        "product_id",
        "sale_price"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"
    WHERE "status" = 'Complete'
      AND TO_TIMESTAMP_NTZ("created_at" / 1000000) < DATE_FROM_PARTS(2024, 7, 1)
),
monthly_product_sales AS (
    /* 2. Join to PRODUCTS (brand must be non-NULL) and aggregate */
    SELECT
        o.month_dt,
        p."name"                      AS product_name,
        p."brand"                     AS product_brand,
        p."category"                  AS product_category,
        COUNT(*)                      AS total_sales,
        SUM(o."sale_price")           AS total_revenue
    FROM order_items_filtered o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
          ON o."product_id" = p."id"
    WHERE p."brand" IS NOT NULL
    GROUP BY
        o.month_dt,
        p."name",
        p."brand",
        p."category"
),
ranked AS (
    /* 3. Rank products per month by sales volume, then revenue */
    SELECT
        month_dt,
        product_name,
        product_brand,
        product_category,
        total_sales,
        total_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY month_dt
            ORDER BY total_sales DESC, total_revenue DESC
        ) AS rn
    FROM monthly_product_sales
)
SELECT
    TO_CHAR(month_dt, 'YYYY-MM')      AS month,
    product_name,
    product_brand                     AS brand,
    product_category                  AS category,
    total_sales,
    ROUND(total_revenue, 2)           AS total_revenue,
    'Complete'                        AS order_status
FROM ranked
WHERE rn = 1
ORDER BY month;