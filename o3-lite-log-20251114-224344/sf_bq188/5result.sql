WITH category_counts AS (                                                -- 1.  total purchase quantity per category
    SELECT 
        p."category",
        COUNT(*) AS purchase_qty
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"  oi
    JOIN "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"     p
          ON p."id" = oi."product_id"
    WHERE oi."status" = 'Complete'                              -- keep only completed purchases
    GROUP BY p."category"
)

, top_category AS (                                                    -- 2.  pick the category with the highest qty
    SELECT 
        "category",
        purchase_qty
    FROM category_counts
    QUALIFY ROW_NUMBER() OVER (ORDER BY purchase_qty DESC) = 1
)

, top_category_products AS (                                           -- 3.  all product-ids that belong to that category
    SELECT p."id" AS product_id
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS" p
    JOIN top_category tc
      ON p."category" = tc."category"
)

, product_page_events AS (                                             -- 4.  events that represent visits to a product page
    SELECT
        e."session_id",
        e."created_at",
        TRY_TO_NUMBER( REGEXP_SUBSTR(e."uri", '[0-9]+') ) AS product_id
    FROM "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."EVENTS" e
    WHERE e."uri" ILIKE '%/product%'                                   -- assumes product pages contain '/product'
)

, filtered_events AS (                                                 -- 5.  keep only product-page events for the top category
    SELECT
        e."session_id",
        e."created_at",
        LEAD(e."created_at") OVER (PARTITION BY e."session_id" 
                                    ORDER BY e."created_at") AS next_created_at
    FROM product_page_events e
    JOIN top_category_products p
      ON e.product_id = p.product_id
)

, time_diffs AS (                                                      -- 6.  compute time (minutes) spent on each product page
    SELECT 
        (next_created_at - "created_at") / 60000000.0 AS minutes_spent -- micro-seconds → minutes
    FROM filtered_events
    WHERE next_created_at IS NOT NULL                                  -- discard last event in a session
          AND next_created_at > "created_at"
)

-- 7.  final result
SELECT 
    tc."category"                                                AS top_product_category,
    tc.purchase_qty                                              AS total_items_purchased,
    ROUND(AVG(td.minutes_spent), 4)                              AS avg_minutes_per_product_page_visit
FROM  top_category              tc
JOIN  time_diffs                td  ON 1=1
GROUP BY tc."category", tc.purchase_qty;