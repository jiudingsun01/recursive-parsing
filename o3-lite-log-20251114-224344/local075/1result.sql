WITH event_details AS (
    /* 1. Attach every event to its product and keep only valid product pages */
    SELECT 
        sch.product_id,
        sch.page_name,
        sce.event_type
    FROM   shopping_cart_events           AS sce
    JOIN   shopping_cart_page_hierarchy   AS sch
           ON sch.page_id = sce.page_id
    WHERE  sce.page_id NOT IN (1,2,12,13)          -- remove non-product pages
),
summary AS (
    /* 2. Count each type of event per product */
    SELECT
        product_id,
        page_name,
        SUM(CASE WHEN event_type = 1 THEN 1 ELSE 0 END) AS views,
        SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS add_to_cart,
        SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS purchases
    FROM   event_details
    GROUP  BY product_id, page_name
)
SELECT
    product_id,
    page_name,
    views               AS product_views,
    add_to_cart         AS added_to_cart,
    /* items left in cart = added to cart minus completed purchases (never negative) */
    CASE 
        WHEN add_to_cart - purchases > 0 THEN add_to_cart - purchases 
        ELSE 0 
    END                 AS left_in_cart,
    purchases           AS actual_purchases
FROM   summary
ORDER  BY product_id;