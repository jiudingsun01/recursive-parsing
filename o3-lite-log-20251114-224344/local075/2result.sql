WITH product_events AS (
    /* all events except those whose page is filtered out */
    SELECT 
        sch.product_id,
        sce.visit_id,
        sce.event_type
    FROM shopping_cart_events              AS sce
    JOIN shopping_cart_page_hierarchy      AS sch
         ON sch.page_id = sce.page_id
    WHERE sce.page_id NOT IN (1,2,12,13)          -- filter out the unwanted pages
          AND sch.product_id IS NOT NULL          -- keep only rows that represent products
),                                               
event_counts AS (
    /* overall counts of each event type for every product */
    SELECT
        product_id,
        COUNT(CASE WHEN event_type = 1 THEN 1 END) AS views_cnt,
        COUNT(CASE WHEN event_type = 2 THEN 1 END) AS add_to_cart_cnt,
        COUNT(CASE WHEN event_type = 3 THEN 1 END) AS purchase_cnt
    FROM product_events
    GROUP BY product_id
),                                               
cart_abandonment AS (
    /* visits where product was added to cart but never purchased */
    SELECT
        product_id,
        COUNT(DISTINCT visit_id) AS left_in_cart_cnt
    FROM product_events
    GROUP BY product_id, visit_id
    HAVING
        SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) > 0  -- at least one add-to-cart
        AND SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) = 0  -- but no purchase
),                                               
cart_abandonment_totals AS (
    /* aggregate left-in-cart counts back to product level */
    SELECT
        product_id,
        SUM(left_in_cart_cnt) AS left_in_cart_cnt
    FROM cart_abandonment
    GROUP BY product_id
)

SELECT
    ec.product_id,
    ec.views_cnt          AS product_views,
    ec.add_to_cart_cnt    AS add_to_cart,
    COALESCE(ca.left_in_cart_cnt,0) AS left_in_cart_without_purchase,
    ec.purchase_cnt       AS actual_purchases
FROM event_counts ec
LEFT JOIN cart_abandonment_totals ca
       ON ec.product_id = ca.product_id
ORDER BY ec.product_id;