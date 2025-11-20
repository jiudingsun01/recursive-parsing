WITH visit_product_activity AS (
    /*  Collect, for every visit-id & product, whether at least one
        view, add-to-cart or purchase event happened               */
    SELECT
        p.product_id                     AS product_id,
        p.page_name                      AS product_name,
        e.visit_id                       AS visit_id,
        MAX(CASE WHEN e.event_type = 1 THEN 1 ELSE 0 END) AS viewed,
        MAX(CASE WHEN e.event_type = 2 THEN 1 ELSE 0 END) AS added,
        MAX(CASE WHEN e.event_type = 3 THEN 1 ELSE 0 END) AS purchased
    FROM            shopping_cart_events          AS e
    INNER JOIN      shopping_cart_page_hierarchy  AS p
           ON  p.page_id = e.page_id
    /* Exclude pages 1, 2, 12 and 13 (home pages, category pages, etc.) */
    WHERE e.page_id NOT IN (1, 2, 12, 13)
    GROUP BY
        p.product_id,
        p.page_name,
        e.visit_id
)

SELECT
    product_id                       AS product_id,
    product_name                     AS product_name,
    SUM(viewed)                      AS view_count,
    SUM(added)                       AS add_to_cart_count,
    SUM(CASE WHEN added = 1 AND purchased = 0
             THEN 1 ELSE 0 END)      AS left_in_cart_count,
    SUM(purchased)                   AS purchase_count
FROM   visit_product_activity
GROUP  BY
    product_id,
    product_name
ORDER BY
    product_id;