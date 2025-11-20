WITH completed_sales AS (                      -- 1. total quantity purchased per product category
    SELECT 
        p."category",
        COUNT(*) AS total_qty
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
    GROUP BY p."category"
),

top_category AS (                              -- 2. category with the highest purchase quantity
    SELECT "category"
    FROM completed_sales
    ORDER BY total_qty DESC
    LIMIT 1
),

product_uris AS (                              -- 3. build exact product page URIs for that category
    SELECT '/products/' || p."sku" AS product_uri
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
    WHERE p."category" = (SELECT "category" FROM top_category)
),

events_with_next AS (                          -- 4. product-page view events + their next event time
    SELECT
        e."session_id",
        e."created_at"                                              AS event_time,
        LEAD(e."created_at") OVER (PARTITION BY e."session_id"
                                   ORDER BY e."created_at")         AS next_event_time
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS" e
    INNER JOIN product_uris pu
            ON e."uri" = pu.product_uri                             -- exact match, no regex
    WHERE e."created_at" IS NOT NULL
),

durations AS (                                   -- 5. minutes spent on each product page visit
    SELECT 
        (next_event_time - event_time) / (1000000.0 * 60) AS minutes_spent
    FROM events_with_next
    WHERE next_event_time IS NOT NULL
          AND next_event_time > event_time                      -- ensure positive duration
)

-- 6. final answer
SELECT
    (SELECT "category" FROM top_category)      AS "top_category",
    ROUND(AVG(minutes_spent), 4)               AS "avg_minutes_per_product_page_visit"
FROM durations;