WITH filtered_events AS (
    /* keep only product-related events and exclude the specified page_ids */
    SELECT  sce.visit_id,
            sce.page_id,
            scph.product_id,
            sce.event_type
    FROM    shopping_cart_events          AS sce
    JOIN    shopping_cart_page_hierarchy  AS scph
           ON scph.page_id = sce.page_id
    WHERE   scph.page_id NOT IN (1, 2, 12, 13)        -- remove unwanted pages
      AND   scph.product_id IS NOT NULL               -- keep rows that relate to a product
),

/* simple event counts per product */
event_counts AS (
    SELECT  product_id,
            SUM(CASE WHEN event_type = 1 THEN 1 ELSE 0 END) AS views,
            SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS add_to_carts,
            SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS purchases
    FROM    filtered_events
    GROUP BY product_id
),

/* add-to-cart events that never led to a purchase in the same visit */
left_in_cart AS (
    SELECT  fe.product_id,
            COUNT(*) AS left_in_cart
    FROM    filtered_events AS fe
    WHERE   fe.event_type = 2
      AND   NOT EXISTS (
                SELECT 1
                FROM   filtered_events AS fe2
                WHERE  fe2.visit_id   = fe.visit_id
                  AND  fe2.product_id = fe.product_id
                  AND  fe2.event_type = 3             -- a purchase did occur
            )
    GROUP BY fe.product_id
)

/* final output */
SELECT  ec.product_id,
        ec.views,
        ec.add_to_carts,
        COALESCE(lc.left_in_cart, 0) AS left_in_cart,
        ec.purchases
FROM    event_counts AS ec
LEFT JOIN left_in_cart AS lc
       ON lc.product_id = ec.product_id
ORDER BY ec.product_id;