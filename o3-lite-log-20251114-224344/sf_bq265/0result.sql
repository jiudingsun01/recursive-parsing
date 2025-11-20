WITH users_2019 AS (
    SELECT 
        "id"   AS user_id,
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE YEAR(TO_TIMESTAMP("created_at" / 1000000)) = 2019
),
orders_2019 AS (
    SELECT 
        "order_id",
        "user_id",
        "num_of_item"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE YEAR(TO_TIMESTAMP("created_at" / 1000000)) = 2019
),
order_totals AS (
    SELECT 
        o."user_id",
        o."order_id",
        SUM(oi."sale_price") AS order_value
    FROM orders_2019 o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
        ON o."order_id" = oi."order_id"
    GROUP BY o."user_id", o."order_id"
),
user_avg_order_value AS (
    SELECT 
        "user_id",
        ROUND(AVG(order_value), 4) AS avg_order_value
    FROM order_totals
    GROUP BY "user_id"
)
SELECT 
    u."email",
    uav.avg_order_value
FROM user_avg_order_value uav
JOIN users_2019 u
    ON uav."user_id" = u.user_id
ORDER BY uav.avg_order_value DESC
LIMIT 10;