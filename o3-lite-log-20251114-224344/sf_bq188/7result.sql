WITH top_category AS (   -- 1. find category with the most purchased items
    SELECT
        p."category",
        COUNT(*) AS qty,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rk
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     p
          ON oi."product_id" = p."id"
    WHERE UPPER(oi."status") <> 'CANCELLED'  -- only count real purchases
    GROUP BY p."category"
),
chosen_category AS (      -- 2. keep the single top category
    SELECT "category"
    FROM   top_category
    WHERE  rk = 1
),
events_enriched AS (      -- 3. parse product_id from each event’s URI
    SELECT
        e."session_id",
        e."user_id",
        e."created_at",
        e."uri",
        TRY_TO_NUMBER(
            REGEXP_SUBSTR(e."uri", '/products/([0-9]+)', 1, 1, 'e', 1)
        ) AS product_id
    FROM   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.EVENTS e
),
events_with_next AS (     -- 4. attach next event timestamp inside each session
    SELECT
        ee.*,
        LEAD(ee."created_at") OVER (PARTITION BY ee."session_id"
                                    ORDER BY ee."created_at") AS next_ts
    FROM   events_enriched ee
),
product_views_top AS (    -- 5. keep product-page views in the top category
    SELECT
        ew."session_id",
        ew."created_at" AS view_ts,
        ew.next_ts
    FROM   events_with_next                 ew
    JOIN   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS p
           ON ew.product_id = p."id"
    JOIN   chosen_category                  c
           ON p."category" = c."category"
    WHERE  ew.product_id IS NOT NULL
      AND  ew.next_ts   IS NOT NULL
),
durations AS (            -- 6. compute minutes spent on each such view
    SELECT
        (next_ts - view_ts) / 60000000.0 AS minutes_spent   -- µs → minutes
    FROM   product_views_top
)
-- 7. final result
SELECT
    (SELECT "category" FROM chosen_category)  AS "top_product_category",
    ROUND(AVG(minutes_spent), 4)             AS "avg_time_per_product_page_min"
FROM   durations;