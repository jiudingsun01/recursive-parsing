WITH first_valid_orders AS (   -- 1. each shopper’s first order that was NOT cancelled and NOT returned
    SELECT 
        "user_id",
        "order_id"
    FROM (
        SELECT
            "user_id",
            "order_id",
            "created_at",
            ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS rn
        FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
        WHERE "status" <> 'Cancelled' 
          AND "returned_at" IS NULL
    )
    WHERE rn = 1
),

category_customer_counts AS (  -- 2. count distinct shoppers per product category in those first good orders
    SELECT
        p."category"                                     AS category,
        COUNT(DISTINCT fvo."user_id")                    AS customer_cnt
    FROM first_valid_orders             fvo
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
        ON fvo."order_id" = oi."order_id"
       AND oi."status" <> 'Cancelled'
       AND oi."returned_at" IS NULL
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
        ON oi."product_id" = p."id"
    GROUP BY p."category"
),

top_category AS (            -- 3. identify the category with the most first-time purchasers
    SELECT 
        category
    FROM category_customer_counts
    ORDER BY customer_cnt DESC
    LIMIT 1                  -- if tie, Snowflake picks one; adjust ordering if needed
)

-- 4. total revenue (non-cancelled & non-returned) for that winning category
SELECT
    tc.category                              AS product_category,
    ROUND(SUM(oi."sale_price"), 4)           AS total_revenue
FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
     ON oi."product_id" = p."id"
JOIN top_category tc
     ON p."category" = tc.category
WHERE oi."status" <> 'Cancelled'
  AND oi."returned_at" IS NULL
GROUP BY tc.category;