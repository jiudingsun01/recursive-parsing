WITH RECURSIVE
    -- 1.  Top-level containers: appear as packaging_id but never as contains_id
    roots(id) AS (
        SELECT DISTINCT pr1.packaging_id
        FROM packaging_relations pr1
        WHERE pr1.packaging_id NOT IN (
              SELECT DISTINCT pr2.contains_id
              FROM packaging_relations pr2
        )
    ),

    -- 2.  Walk the hierarchy, multiplying quantities along each path
    hier(root_id, item_id, qty) AS (
        /* direct children of each root */
        SELECT r.id            AS root_id,
               pr.contains_id  AS item_id,
               pr.qty          AS qty
        FROM roots r
        JOIN packaging_relations pr
              ON pr.packaging_id = r.id

        UNION ALL

        /* descendants, multiplying the quantities */
        SELECT h.root_id,
               pr.contains_id,
               h.qty * pr.qty
        FROM hier h
        JOIN packaging_relations pr
              ON pr.packaging_id = h.item_id
    )

-- 3.  Sum quantities per (root, item) and keep those exceeding 500
SELECT  p_root.name  AS container_name,
        p_item.name  AS item_name
FROM (
    SELECT  root_id,
            item_id,
            SUM(qty) AS total_qty
    FROM hier
    GROUP BY root_id, item_id
    HAVING SUM(qty) > 500
) AS x
JOIN packaging AS p_root  ON p_root.id = x.root_id
JOIN packaging AS p_item  ON p_item.id = x.item_id;