WITH first_valid_orders AS (   -- 1. first non-cancelled & non-returned order for every customer
    SELECT
        "order_id",
        "user_id"
    FROM (
        SELECT
            "order_id",
            "user_id",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS rn
        FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
        WHERE "status" <> 'Cancelled'
          AND "returned_at" IS NULL
    )
    WHERE rn = 1
),

category_customer_counts AS (  -- 2. customers per product category in those first orders
    SELECT
        P."category",
        COUNT(DISTINCT F."user_id") AS customer_cnt
    FROM first_valid_orders               F
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS O
         ON O."order_id" = F."order_id"
        AND O."status" <> 'Cancelled'
        AND O."returned_at" IS NULL
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     P
         ON P."id" = O."product_id"
    GROUP BY P."category"
),

top_category AS (              -- 3. category with the highest customer count
    SELECT
        "category"
    FROM category_customer_counts
    ORDER BY customer_cnt DESC
    LIMIT 1
)

-- 4. total revenue for that top category (across all completed / non-returned order items)
SELECT
    P."category"                        AS top_category,
    ROUND(SUM(O."sale_price"), 4)       AS total_revenue
FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS O
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS P
     ON P."id" = O."product_id"
WHERE O."status" <> 'Cancelled'
  AND O."returned_at" IS NULL
  AND P."category" IN (SELECT "category" FROM top_category)
GROUP BY P."category";