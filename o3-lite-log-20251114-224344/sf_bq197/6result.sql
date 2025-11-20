WITH order_items_filtered AS (
    /* 1.  Keep only completed order–items and convert the micro-seconds
          timestamp to a month bucket                                         */
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP_LTZ("created_at" / 1000000))   AS "month_start",
        "product_id",
        COALESCE("sale_price",0)                               AS "sale_price"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"
    WHERE "status" = 'Complete'
),
product_data AS (
    /* 2.  Bring in product attributes (brand must be present)                */
    SELECT
        "id"                        AS "product_id",
        "name"                      AS "product_name",
        "brand",
        "category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"
    WHERE "brand" IS NOT NULL
),
monthly_product_sales AS (
    /* 3.  Aggregate sales per month & product                                */
    SELECT
        oi."month_start",
        p."product_name",
        p."brand",
        p."category",
        COUNT(*)                                         AS "total_sales",
        ROUND(SUM(oi."sale_price"),2)                    AS "total_revenue"
    FROM order_items_filtered  oi
    JOIN product_data           p   ON p."product_id" = oi."product_id"
    WHERE oi."month_start" < DATE('2024-07-01')          -- prior to Jul-2024
    GROUP BY 1,2,3,4
),
ranked_products AS (
    /* 4.  Rank products inside each month:
           1st by sales volume, 2nd by revenue                               */
    SELECT
        mps.*,
        ROW_NUMBER() OVER (PARTITION BY mps."month_start"
                           ORDER BY mps."total_sales" DESC,
                                    mps."total_revenue" DESC) AS rn
    FROM monthly_product_sales mps
)
-- 5.  Pick the monthly top performer and present the report
SELECT
    TO_CHAR("month_start",'YYYY-MM')   AS "month",
    "product_name",
    "brand",
    "category",
    "total_sales",
    "total_revenue",
    'Complete'                         AS "order_status"
FROM ranked_products
WHERE rn = 1
ORDER BY "month_start";