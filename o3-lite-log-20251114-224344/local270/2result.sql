WITH RECURSIVE
    /* 1. top-level containers (never included inside any other container) */
    top_packages AS (
        SELECT DISTINCT packaging_id AS top_id
        FROM packaging_relations
        WHERE packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
    ),

    /* 2. Walk the hierarchy, multiplying quantities along each path */
    hierarchy(top_id, item_id, qty_total) AS (
        -- direct children of each top-level container
        SELECT tp.top_id,
               pr.contains_id,
               pr.qty
        FROM top_packages tp
        JOIN packaging_relations pr
          ON pr.packaging_id = tp.top_id

        UNION ALL

        -- descendants of children that are themselves containers
        SELECT h.top_id,
               pr.contains_id,
               h.qty_total * pr.qty
        FROM hierarchy h
        JOIN packaging_relations pr
          ON pr.packaging_id = h.item_id
    )

/* 3. items whose accumulated quantity within their top container > 500 */
SELECT  p_top.name  AS top_container_name,
        p_item.name AS item_name
FROM (
        SELECT  top_id,
                item_id,
                SUM(qty_total) AS total_qty
        FROM    hierarchy
        GROUP BY top_id, item_id
        HAVING  SUM(qty_total) > 500
     ) AS agg
JOIN packaging p_top  ON p_top.id  = agg.top_id
JOIN packaging p_item ON p_item.id = agg.item_id
ORDER BY p_top.name, p_item.name;