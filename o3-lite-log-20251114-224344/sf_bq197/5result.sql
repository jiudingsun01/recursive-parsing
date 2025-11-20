WITH completed_items AS (
    /* All order items that were completed */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("oi"."created_at" / 1000000))                               AS month_start,
        TO_CHAR(DATE_TRUNC('month', TO_TIMESTAMP("oi"."created_at" / 1000000)), 'YYYY-MM')           AS month,
        "oi"."product_id",
        "oi"."sale_price"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" AS "oi"
    WHERE "oi"."status" = 'Complete'
),
items_with_product AS (
    /* Attach product details and keep rows with non-null brands */
    SELECT
        ci.month_start,
        ci.month,
        p."name"       AS product_name,
        p."brand"      AS product_brand,
        p."category"   AS category,
        ci."sale_price" AS sale_price            -- explicit alias so we can reference unquoted later
    FROM completed_items AS ci
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" AS p
          ON ci."product_id" = p."id"
    WHERE p."brand" IS NOT NULL
),
monthly_product_sales AS (
    /* Aggregate sales and revenue by product per month */
    SELECT
        month_start,
        month,
        product_name,
        product_brand,
        category,
        COUNT(*)        AS total_sales,
        SUM(sale_price) AS total_revenue
    FROM items_with_product
    GROUP BY month_start, month, product_name, product_brand, category
),
ranked_products AS (
    /* Rank products within each month */
    SELECT
        mps.*,
        ROW_NUMBER() OVER (
            PARTITION BY month_start
            ORDER BY total_sales DESC, total_revenue DESC
        ) AS rn
    FROM monthly_product_sales AS mps
)
SELECT
    month                                   AS "month",
    product_name                            AS "product_name",
    product_brand                           AS "brand",
    category                                AS "category",
    total_sales                             AS "total_sales",
    ROUND(total_revenue, 2)                 AS "total_revenue",
    'Complete'                              AS "order_status"
FROM ranked_products
WHERE rn = 1
  AND month_start < DATE '2024-07-01'
ORDER BY month_start;