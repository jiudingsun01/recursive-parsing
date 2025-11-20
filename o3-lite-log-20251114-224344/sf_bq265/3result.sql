WITH users_2019 AS (   -- users who registered in 2019
    SELECT 
        "id",
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE( TO_TIMESTAMP_NTZ("created_at" / 1000000) ) 
          BETWEEN '2019-01-01' AND '2019-12-31'
),

orders_2019 AS (      -- those users’ orders created in 2019
    SELECT
        o."order_id",
        o."user_id",
        o."num_of_item"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"  o
    JOIN users_2019 u
      ON o."user_id" = u."id"
    WHERE TO_DATE( TO_TIMESTAMP_NTZ(o."created_at" / 1000000) ) 
          BETWEEN '2019-01-01' AND '2019-12-31'
),

order_values AS (     -- compute value of each order
    SELECT
        o."user_id",
        oi."order_id",
        o."num_of_item" * AVG(oi."sale_price") AS order_value   -- avg sale price per order
    FROM orders_2019 o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
      ON o."order_id" = oi."order_id"
    GROUP BY o."user_id", oi."order_id", o."num_of_item"
),

user_aov AS (         -- average order value per user
    SELECT
        u."email",
        ROUND( SUM(ov.order_value) / COUNT(DISTINCT ov."order_id"), 4) AS avg_order_value
    FROM order_values ov
    JOIN users_2019  u
      ON ov."user_id" = u."id"
    GROUP BY u."email"
)

SELECT 
    "email"
FROM user_aov
ORDER BY avg_order_value DESC
FETCH FIRST 10 ROWS;