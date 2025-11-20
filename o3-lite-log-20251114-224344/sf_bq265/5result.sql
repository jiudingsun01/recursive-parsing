WITH
-- users who registered in 2019
users_2019 AS (
    SELECT 
        "id"         AS user_id,
        "email"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE EXTRACT( YEAR FROM TO_TIMESTAMP_NTZ("created_at" / 1000000) ) = 2019
),

-- orders placed in 2019 (keep the order_id list)
orders_2019 AS (
    SELECT 
        "order_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE EXTRACT( YEAR FROM TO_TIMESTAMP_NTZ("created_at" / 1000000) ) = 2019
),

-- order-level totals (only completed items constitute a purchase)
order_totals AS (
    SELECT
        oi."order_id",
        oi."user_id",
        SUM(oi."sale_price") AS order_value            -- total spent on that order
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    WHERE oi."status" = 'Complete'
    GROUP BY oi."order_id", oi."user_id"
),

-- keep only those order totals that belong to 2019 orders
order_totals_2019 AS (
    SELECT 
        ot.*
    FROM order_totals ot
    JOIN orders_2019 o19
          ON ot."order_id" = o19."order_id"
)

-- final ranking
SELECT
    u."email",
    ROUND( SUM(ot.order_value) / COUNT(DISTINCT ot."order_id"), 4 ) AS average_order_value
FROM users_2019 u
JOIN order_totals_2019 ot
      ON u.user_id = ot."user_id"
GROUP BY u."email"
ORDER BY average_order_value DESC
LIMIT 10;