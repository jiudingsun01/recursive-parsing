/* 1. Identify users who registered in 2019                          */
WITH users_2019 AS ( 
    SELECT "id" AS "user_id", "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE EXTRACT(year FROM TO_TIMESTAMP("created_at" / 1000000)) = 2019
),

/* 2. Orders placed in 2019 (exclude cancelled orders)              */
orders_2019 AS (
    SELECT "order_id", "user_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE EXTRACT(year FROM TO_TIMESTAMP("created_at" / 1000000)) = 2019
      AND "status" <> 'Cancelled'
),

/* 3. Calculate revenue per order (sum of sale_price for its items) */
order_revenue AS (
    SELECT oi."order_id",
           oi."user_id",
           SUM(oi."sale_price") AS "order_total"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS oi
    JOIN orders_2019 o
      ON oi."order_id" = o."order_id"
    GROUP BY oi."order_id", oi."user_id"
),

/* 4. Compute average order value (AOV) per user                    */
user_aov AS (
    SELECT "user_id",
           SUM("order_total")           AS "total_revenue",
           COUNT(DISTINCT "order_id")   AS "total_orders",
           SUM("order_total") / COUNT(DISTINCT "order_id") AS "avg_order_value"
    FROM order_revenue
    GROUP BY "user_id"
)

/* 5. Return top-10 users by highest AOV with their email addresses */
SELECT u."email"
FROM   user_aov ua
JOIN   users_2019 u
  ON   u."user_id" = ua."user_id"
ORDER BY ua."avg_order_value" DESC
LIMIT 10;