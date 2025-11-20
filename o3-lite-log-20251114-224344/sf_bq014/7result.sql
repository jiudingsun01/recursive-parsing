WITH orders_filtered AS (   /* keep only non-cancelled & non-returned orders */
    SELECT  "order_id",
            "user_id",
            "created_at"
    FROM    THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"
    WHERE   "status" <> 'Cancelled'
      AND   "returned_at" IS NULL
),

first_orders AS (          /* earliest qualifying order per customer */
    SELECT  "user_id",
            MIN("created_at") AS first_created_at
    FROM    orders_filtered
    GROUP BY "user_id"
),

first_order_ids AS (       /* get the order_id(s) that match the first_created_at */
    SELECT  o."order_id",
            o."user_id"
    FROM    orders_filtered o
    JOIN    first_orders f
      ON    o."user_id" = f."user_id"
     AND    o."created_at" = f.first_created_at
),

first_order_items AS (     /* items in those first orders, also excluding cancelled / returned items */
    SELECT  oi."order_id",
            oi."user_id",
            oi."product_id",
            oi."sale_price"
    FROM    THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS" oi
    JOIN    first_order_ids fo
      ON    oi."order_id" = fo."order_id"
     AND    oi."user_id"   = fo."user_id"
    WHERE   oi."status"    <> 'Cancelled'
      AND   oi."returned_at" IS NULL
),

category_stats AS (        /* number of customers & revenue per product category */
    SELECT  p."category"                         AS product_category,
            COUNT(DISTINCT foi."user_id")        AS customers_first_purchase,
            SUM(foi."sale_price")                AS revenue
    FROM    first_order_items foi
    JOIN    THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
      ON    foi."product_id" = p."id"
    GROUP BY p."category"
),

ranked AS (                /* pick the category with the most first-time customers */
    SELECT  *,
            RANK() OVER (ORDER BY customers_first_purchase DESC) AS rnk
    FROM    category_stats
)

SELECT  product_category,
        ROUND(revenue, 4) AS revenue
FROM    ranked
WHERE   rnk = 1;