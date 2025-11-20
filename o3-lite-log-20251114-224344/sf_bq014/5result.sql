WITH first_orders AS (   -- 1. users' first orders that are neither cancelled nor returned
    SELECT 
        "user_id",
        "order_id",
        ROW_NUMBER() OVER (PARTITION BY "user_id" ORDER BY "created_at") AS rn
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "status" <> 'Cancelled'
      AND "returned_at" IS NULL
), 

first_valid_orders AS (  -- keep only the very first valid order per user
    SELECT "user_id", "order_id"
    FROM first_orders
    WHERE rn = 1
), 

first_order_items AS (   -- 2. items within those first valid orders, excluding cancelled/returned items
    SELECT 
        oi."user_id",
        oi."order_id",
        oi."product_id",
        oi."sale_price"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    JOIN first_valid_orders fo
      ON fo."order_id" = oi."order_id"
     AND fo."user_id"  = oi."user_id"
    WHERE oi."status" NOT IN ('Cancelled','Returned')
      AND oi."returned_at" IS NULL
), 

category_customer_counts AS (  -- 3. count distinct customers per product category
    SELECT 
        p."category",
        COUNT(DISTINCT foi."user_id") AS customer_cnt
    FROM first_order_items foi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON p."id" = foi."product_id"
    GROUP BY p."category"
), 

top_category AS (  -- 4. identify the category with the highest customer count
    SELECT "category"
    FROM (
        SELECT 
            "category",
            customer_cnt,
            RANK() OVER (ORDER BY customer_cnt DESC) AS rnk
        FROM category_customer_counts
    )
    WHERE rnk = 1
), 

revenue_top_category AS (  -- 5. total revenue for that top category within the first orders
    SELECT 
        p."category",
        SUM(foi."sale_price") AS revenue
    FROM first_order_items foi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON p."id" = foi."product_id"
    JOIN top_category tc
      ON tc."category" = p."category"
    GROUP BY p."category"
)

SELECT 
    "category",
    ROUND(revenue, 4) AS "revenue_first_orders_top_category"
FROM revenue_top_category;