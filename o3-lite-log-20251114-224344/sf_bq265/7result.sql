WITH users_2019 AS (
    SELECT 
        "id",
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_TIMESTAMP("created_at"/1000000) >= '2019-01-01'
      AND TO_TIMESTAMP("created_at"/1000000) <  '2020-01-01'
), 

orders_2019 AS (
    SELECT
        "order_id",
        "user_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE "status" = 'Complete'                              -- completed purchases only
      AND TO_TIMESTAMP("created_at"/1000000) >= '2019-01-01'
      AND TO_TIMESTAMP("created_at"/1000000) <  '2020-01-01'
),

order_values AS (
    SELECT
        "order_id",
        SUM("sale_price") AS order_value                      -- total value for each order
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"
    GROUP BY "order_id"
),

user_avg_order_value AS (
    SELECT
        o."user_id",
        ROUND(AVG(ov.order_value), 4) AS avg_order_value      -- average order value per user
    FROM orders_2019 o
    JOIN order_values ov
      ON o."order_id" = ov."order_id"
    GROUP BY o."user_id"
)

SELECT 
    u."email",
    uao.avg_order_value
FROM user_avg_order_value uao
JOIN users_2019 u
  ON uao."user_id" = u."id"
ORDER BY uao.avg_order_value DESC
LIMIT 10;