WITH filtered_events AS (
    /* keep only valid product pages and the events we care about */
    SELECT
        e.visit_id,
        h.product_id,
        e.event_type
    FROM shopping_cart_events            AS e
    JOIN shopping_cart_page_hierarchy    AS h
         ON e.page_id = h.page_id
    WHERE e.page_id NOT IN (1,2,12,13)        -- strip the requested pages
      AND h.product_id IS NOT NULL            -- make sure it really is a product
),
/* visits-product combinations where the item was added to cart */
add_events AS (
    SELECT DISTINCT visit_id, product_id
    FROM filtered_events
    WHERE event_type = 2                     -- add-to-cart
),
/* visits-product combinations where the item was purchased */
purchase_events AS (
    SELECT DISTINCT visit_id, product_id
    FROM filtered_events
    WHERE event_type = 3                     -- purchase
),
/* add-to-cart lines that never turned into a purchase */
left_in_cart AS (
    SELECT a.product_id,
           COUNT(*) AS left_in_cart_without_purchase
    FROM add_events  AS a
    LEFT JOIN purchase_events AS p
           ON a.visit_id  = p.visit_id
          AND a.product_id = p.product_id
    WHERE p.visit_id IS NULL                 -- no purchase found
    GROUP BY a.product_id
),
/* raw event counts (views, add-to-carts, purchases) */
event_counts AS (
    SELECT
        product_id,
        SUM(CASE WHEN event_type = 1 THEN 1 ELSE 0 END) AS views,
        SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS adds_to_cart,
        SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS purchases
    FROM filtered_events
    GROUP BY product_id
)
/* final answer */
SELECT
    e.product_id,
    e.views,
    e.adds_to_cart,
    COALESCE(l.left_in_cart_without_purchase, 0) AS left_in_cart_without_purchase,
    e.purchases
FROM event_counts AS e
LEFT JOIN left_in_cart AS l
       ON e.product_id = l.product_id
ORDER BY e.product_id;