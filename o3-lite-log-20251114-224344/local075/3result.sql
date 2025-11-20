WITH filtered_events AS (       -- 1. keep only relevant page_ids
    SELECT  e.visit_id,
            e.page_id,
            e.event_type
    FROM    shopping_cart_events AS e
    WHERE   e.page_id NOT IN (1,2,12,13)
),
product_events AS (            -- 2. attach product details
    SELECT  fe.visit_id,
            p.product_id,
            p.page_name,
            p.product_category,
            fe.event_type
    FROM    filtered_events            AS fe
    JOIN    shopping_cart_page_hierarchy AS p
           ON p.page_id = fe.page_id
    WHERE   p.product_id IS NOT NULL
),
------------------------------------------------------------------
-- 3.  overall event counts (views / adds / purchases)
overall_counts AS (
    SELECT  product_id,
            page_name,
            product_category,
            SUM(CASE WHEN event_type = 1 THEN 1 ELSE 0 END) AS views,
            SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS adds,
            SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS purchases
    FROM    product_events
    GROUP BY product_id, page_name, product_category
),
------------------------------------------------------------------
-- 4.  visits where a product was added but never purchased
visit_level AS (
    SELECT  product_id,
            page_name,
            product_category,
            visit_id,
            SUM(CASE WHEN event_type = 2 THEN 1 ELSE 0 END) AS add_cnt,
            SUM(CASE WHEN event_type = 3 THEN 1 ELSE 0 END) AS buy_cnt
    FROM    product_events
    GROUP BY product_id, page_name, product_category, visit_id
),
left_in_cart AS (               -- 5. flag and total “left in cart” occurrences
    SELECT  product_id,
            page_name,
            product_category,
            SUM(CASE WHEN add_cnt > 0 AND buy_cnt = 0 THEN 1 ELSE 0 END) AS left_cnt
    FROM    visit_level
    GROUP BY product_id, page_name, product_category
)
------------------------------------------------------------------
SELECT  oc.product_id,
        oc.page_name,
        oc.product_category,
        oc.views      AS total_product_views,
        oc.adds       AS total_adds_to_cart,
        COALESCE(li.left_cnt,0) AS left_in_cart_without_purchase,
        oc.purchases  AS total_purchases
FROM    overall_counts AS oc
LEFT JOIN left_in_cart AS li
       ON oc.product_id      = li.product_id
      AND oc.page_name       = li.page_name
      AND oc.product_category= li.product_category
ORDER BY oc.product_id;