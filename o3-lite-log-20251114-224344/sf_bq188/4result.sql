/*--------------------------------------------------------------------
  1.   Identify the product category with the highest quantity sold
       (count of ORDER_ITEMS with status = 'Complete').

  2.   For that category, measure the time (in minutes) between each
       product-detail page view and the very next event within the same
       session.

  3.   Return the average of those page-view durations.
--------------------------------------------------------------------*/
WITH

-- 1. Top-selling category
top_category AS (
    SELECT
        p."category"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
    GROUP BY p."category"
    ORDER BY COUNT(*) DESC
    LIMIT 1
),

-- 2. Every event plus the timestamp of the next event in the same session
events_with_next AS (
    SELECT
        e."session_id",
        e."created_at",
        e."uri",
        LEAD(e."created_at") OVER (PARTITION BY e."session_id" ORDER BY e."created_at") 
            AS next_created_at
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS" e
),

-- 3. Keep only product-detail page views and extract numeric product_id from the URI
product_page_events AS (
    SELECT
        ew."session_id",
        ew."created_at",
        ew.next_created_at,
        TRY_TO_NUMBER(
            REGEXP_SUBSTR(ew."uri", '/products/([0-9]+)', 1, 1, 'e', 1)
        ) AS product_id
    FROM events_with_next ew
    WHERE ew.next_created_at IS NOT NULL               -- must have a following event
      AND ew."uri" ILIKE '/products/%'                 -- product page pattern
      AND TRY_TO_NUMBER(
            REGEXP_SUBSTR(ew."uri", '/products/([0-9]+)', 1, 1, 'e', 1)
          ) IS NOT NULL                                -- ensure we captured an id
),

-- 4. Attach product & filter to the single top category
views_top_category AS (
    SELECT
        tc."category",
        (ppe.next_created_at - ppe."created_at") / 60000000.0   AS minutes_spent
    FROM product_page_events                      ppe
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
          ON p."id" = ppe.product_id
    JOIN top_category tc
          ON p."category" = tc."category"
    WHERE (ppe.next_created_at - ppe."created_at") > 0          -- disregard non-positive gaps
)

-- 5. Final result
SELECT
    tc."category"                                                   AS "TOP_CATEGORY_BY_QUANTITY",
    ROUND(COALESCE(AVG(vtc.minutes_spent), 0), 4)                   AS "AVG_MINUTES_PER_PRODUCT_PAGE_VISIT"
FROM top_category tc
LEFT JOIN views_top_category vtc
       ON vtc."category" = tc."category"
GROUP BY tc."category";