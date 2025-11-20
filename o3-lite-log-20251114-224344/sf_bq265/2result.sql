WITH users_2019 AS (
    -- Users who registered in 2019
    SELECT 
        "id"      AS user_id,
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE YEAR( TO_TIMESTAMP_NTZ("created_at" / 1000000) ) = 2019
), 

orders_2019 AS (
    -- 2019 orders that resulted in a purchase (exclude cancelled)
    SELECT
        "order_id",
        "user_id",
        "num_of_item"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE YEAR( TO_TIMESTAMP_NTZ("created_at" / 1000000) ) = 2019
      AND LOWER("status") <> 'cancelled'
), 

order_values AS (
    -- Calculate each order's total value: num_of_item * average sale_price in that order
    SELECT
        o."user_id",
        o."order_id",
        o."num_of_item" * AVG(oi."sale_price") AS order_value
    FROM orders_2019 o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
      ON o."order_id" = oi."order_id"
    GROUP BY 
        o."user_id",
        o."order_id",
        o."num_of_item"
), 

user_aov AS (
    -- Average order value per user
    SELECT
        u."email",
        AVG(ov.order_value) AS avg_order_value
    FROM users_2019 u
    JOIN order_values ov
      ON u.user_id = ov."user_id"
    GROUP BY 
        u."email"
)

-- Top 10 users by highest average order value
SELECT 
    "email"
FROM user_aov
ORDER BY 
    avg_order_value DESC
LIMIT 10;