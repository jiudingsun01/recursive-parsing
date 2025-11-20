WITH "USER_REG_2019" AS (
    /* Users who registered in 2019 */
    SELECT 
        "id"        AS "user_id",
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) 
          BETWEEN '2019-01-01' AND '2019-12-31'
),
"ORDERS_2019" AS (
    /* Orders created in 2019 (i.e., purchases made in 2019) */
    SELECT
        "order_id",
        "user_id",
        "num_of_item"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) 
          BETWEEN '2019-01-01' AND '2019-12-31'
),
"ORDER_VALUE_PER_ORDER" AS (
    /* For each order, calculate order value = num_of_item * average sale_price in that order */
    SELECT
        o."user_id",
        o."order_id",
        o."num_of_item" * AVG(oi."sale_price") AS "order_value"
    FROM "ORDERS_2019" o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
      ON o."order_id" = oi."order_id"
    GROUP BY 
        o."user_id",
        o."order_id",
        o."num_of_item"
),
"USER_AVG_ORDER_VALUE" AS (
    /* For each user: total value / total number of orders */
    SELECT
        "user_id",
        SUM("order_value")                                AS "total_value",
        COUNT(DISTINCT "order_id")                        AS "total_orders",
        SUM("order_value") / COUNT(DISTINCT "order_id")   AS "avg_order_value"
    FROM "ORDER_VALUE_PER_ORDER"
    GROUP BY "user_id"
)
SELECT
    u."email"
FROM "USER_AVG_ORDER_VALUE" v
JOIN "USER_REG_2019" u
  ON v."user_id" = u."user_id"
ORDER BY 
    v."avg_order_value" DESC
LIMIT 10;