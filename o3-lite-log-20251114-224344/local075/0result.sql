WITH product_events AS (
    SELECT
        p."product_id",
        e."event_type"
    FROM "shopping_cart_events"      AS e
    JOIN "shopping_cart_page_hierarchy" AS p
         ON e."page_id" = p."page_id"
    /* keep only real product-level pages */
    WHERE e."page_id" NOT IN (1,2,12,13)
      AND p."product_id" IS NOT NULL
),

event_counts AS (
    SELECT
        product_id,
        SUM(CASE WHEN event_type = 1 THEN 1 ELSE 0 END) AS views,
        SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS add_to_cart,
        SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS purchases
    FROM product_events
    GROUP BY product_id
)

SELECT
    product_id,
    views,
    add_to_cart,
    (add_to_cart - purchases) AS left_in_cart,
    purchases
FROM event_counts
ORDER BY product_id;