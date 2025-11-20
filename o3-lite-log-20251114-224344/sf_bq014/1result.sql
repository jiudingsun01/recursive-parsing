WITH first_valid_orders AS (      -- 1. First non-cancelled / non-returned order per user
    SELECT
        "order_id",
        "user_id"
    FROM (
        SELECT
            "order_id",
            "user_id",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS rn
        FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
        WHERE "status" NOT IN ('Cancelled','Returned')
          AND "returned_at" IS NULL
    )
    WHERE rn = 1
),
category_metrics AS (            -- 2. Customer count in first orders + total revenue per category
    SELECT
        p."category",
        COUNT(DISTINCT CASE WHEN fvo."user_id" IS NOT NULL THEN fvo."user_id" END) AS customer_count,
        SUM(oi."sale_price") AS revenue
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON p."id" = oi."product_id"
    LEFT JOIN first_valid_orders fvo
      ON fvo."order_id" = oi."order_id"
    WHERE oi."status" NOT IN ('Cancelled','Returned')
      AND oi."returned_at" IS NULL
    GROUP BY p."category"
),
top_category AS (                -- 3. Category with highest customer_count
    SELECT *
    FROM category_metrics
    QUALIFY ROW_NUMBER() OVER (ORDER BY customer_count DESC) = 1
)
SELECT
    "category"                AS product_category,
    customer_count            AS customers_in_first_valid_order,
    ROUND(revenue, 4)         AS total_revenue
FROM top_category;