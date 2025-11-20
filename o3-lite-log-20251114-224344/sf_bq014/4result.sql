WITH valid_orders AS (               -- all orders that were neither cancelled nor returned
    SELECT 
        "order_id",
        "user_id",
        "created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS
    WHERE "status" <> 'Cancelled'
      AND "returned_at" IS NULL
),                                   
first_good_order AS (                -- the first such order per customer
    SELECT 
        "user_id",
        MIN("created_at") AS first_created_at
    FROM valid_orders
    GROUP BY "user_id"
),                                   
first_good_order_ids AS (            -- keep order-id(s) that match the first purchase timestamp
    SELECT v."order_id",
           v."user_id"
    FROM valid_orders v
    JOIN first_good_order f
      ON v."user_id" = f."user_id"
     AND v."created_at" = f.first_created_at
),                                   
first_order_items AS (               -- items included in those first orders
    SELECT 
        o."user_id",
        p."category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  o
    JOIN first_good_order_ids f
      ON o."order_id" = f."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS p
      ON o."product_id" = p."id"
    WHERE o."status" <> 'Cancelled'
      AND o."returned_at" IS NULL
),                                   
category_customer_counts AS (        -- number of distinct customers whose first order contained each category
    SELECT 
        "category",
        COUNT(DISTINCT "user_id") AS customers_cnt
    FROM first_order_items
    GROUP BY "category"
),                                   
top_category AS (                    -- category with the highest such customer count
    SELECT 
        "category"
    FROM category_customer_counts
    ORDER BY customers_cnt DESC
    LIMIT 1
)
SELECT 
    p."category"                                       AS product_category,
    ROUND(SUM(oi."sale_price"), 4)                     AS revenue
FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
  ON oi."product_id" = p."id"
JOIN top_category tc
  ON p."category" = tc."category"
WHERE oi."status" <> 'Cancelled'                       -- consider only completed (non-cancelled) items
  AND oi."returned_at" IS NULL                         -- exclude returned items
GROUP BY p."category";