WITH user_2019 AS (
    -- users who registered in 2019
    SELECT 
        "id"   AS user_id,
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) BETWEEN '2019-01-01' AND '2019-12-31'
), 

orders_2019 AS (
    -- 2019 orders that are not cancelled
    SELECT
        "order_id",
        "user_id",
        "num_of_item"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) BETWEEN '2019-01-01' AND '2019-12-31'
      AND "status" <> 'Cancelled'
), 

order_price AS (
    -- average sale price per order (exclude cancelled items)
    SELECT
        "order_id",
        AVG("sale_price") AS avg_sale_price
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS
    WHERE "status" <> 'Cancelled'
    GROUP BY "order_id"
), 

order_value AS (
    -- value of each order = number of items * average sale price
    SELECT
        o."user_id",
        o."order_id",
        o."num_of_item" * op.avg_sale_price AS order_value
    FROM orders_2019 o
    JOIN order_price op
      ON o."order_id" = op."order_id"
), 

user_aov AS (
    -- average order value per user
    SELECT
        u."email",
        SUM(ov.order_value) / COUNT(DISTINCT ov."order_id") AS average_order_value
    FROM user_2019 u
    JOIN order_value ov
      ON u.user_id = ov."user_id"
    GROUP BY u."email"
)

SELECT 
    "email"
FROM user_aov
ORDER BY average_order_value DESC
LIMIT 10;