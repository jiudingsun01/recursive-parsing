WITH top_category AS (   -- 1) Category with the largest number of purchased items
    SELECT 
        p."category",
        COUNT(*) AS total_qty
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" <> 'Cancelled'        -- exclude cancelled items
    GROUP BY p."category"
    ORDER BY total_qty DESC
    LIMIT 1
),

product_ids AS (         -- 2) Product IDs that belong to that top category
    SELECT "id"
    FROM   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"
    WHERE  "category" = (SELECT "category" FROM top_category)
),

product_page_events AS ( -- 3) Product-page view events for those products
    SELECT
        e."session_id",
        e."created_at" AS "created_at",
        TO_NUMBER( REGEXP_SUBSTR(e."uri", '/product/([0-9]+)', 1, 1, 'e', 1) ) AS "product_id"
    FROM   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS" e
    WHERE  REGEXP_LIKE(e."uri", '/product/\\d+')
),

sequenced_events AS (    -- 4) Attach timestamp of the next event in the same session
    SELECT
        e."session_id",
        e."created_at"                                                        AS "created_at",
        LEAD(e."created_at") OVER (PARTITION BY e."session_id"
                                   ORDER BY e."created_at")                   AS "next_created_at"
    FROM   product_page_events e
    JOIN   product_ids p
           ON e."product_id" = p."id"
)

-- 5) Calculate average minutes from product view to next event
SELECT
    (SELECT "category" FROM top_category) AS "product_category_with_max_purchases",
    ROUND(AVG( ("next_created_at" - "created_at") / 60000000.0 ), 4)          AS "avg_minutes_per_product_page_view"
FROM   sequenced_events
WHERE  "next_created_at" IS NOT NULL;