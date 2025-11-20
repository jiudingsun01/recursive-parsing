WITH valid_orders AS (
    SELECT
        "order_id",
        "user_id",
        "created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
      AND "returned_at" IS NULL
),
first_valid_order_per_user AS (
    SELECT
        "user_id",
        "order_id"
    FROM (
        SELECT
            "user_id",
            "order_id",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS rn
        FROM valid_orders
    )
    WHERE rn = 1
),
first_order_items AS (
    SELECT
        foi."user_id",
        oi."product_id"
    FROM first_valid_order_per_user foi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
      ON foi."order_id" = oi."order_id"
),
category_customer_counts AS (
    SELECT
        p."category",
        COUNT(DISTINCT foi."user_id") AS customer_cnt
    FROM first_order_items foi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS p
      ON foi."product_id" = p."id"
    GROUP BY p."category"
),
top_category AS (
    SELECT
        "category"
    FROM category_customer_counts
    ORDER BY customer_cnt DESC, "category"
    LIMIT 1
)
SELECT
    tc."category"                                   AS category_with_most_first_time_customers,
    ROUND(SUM(oi."sale_price"), 4)                  AS revenue
FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS p
  ON oi."product_id" = p."id"
JOIN top_category tc
  ON p."category" = tc."category"
WHERE oi."status" <> 'Cancelled'
  AND oi."returned_at" IS NULL
GROUP BY tc."category";