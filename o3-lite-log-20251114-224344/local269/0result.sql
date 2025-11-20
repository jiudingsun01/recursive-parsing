WITH RECURSIVE
    -- 1. expand every packaging combination down to its leaf-level items
    pkg_tree(root_id, contains_id, qty_mult) AS (
        -- starting rows (direct children)
        SELECT
            pr.packaging_id        AS root_id,
            pr.contains_id,
            pr.qty                 AS qty_mult
        FROM packaging_relations pr
        
        UNION ALL
        
        -- recurse while the current item itself contains other items
        SELECT
            t.root_id,
            pr.contains_id,
            t.qty_mult * pr.qty    -- multiply quantities along the path
        FROM pkg_tree t
        JOIN packaging_relations pr
              ON pr.packaging_id = t.contains_id
    ),

    -- 2. keep only the leaf nodes (items that contain nothing further)
    leaf_items AS (
        SELECT
            pt.root_id,
            pt.qty_mult
        FROM pkg_tree pt
        LEFT JOIN packaging_relations nxt
               ON nxt.packaging_id = pt.contains_id
        WHERE nxt.packaging_id IS NULL          -- true leaf: no further expansion
    ),

    -- 3. total leaf quantities for each top-level package
    totals AS (
        SELECT
            root_id,
            SUM(qty_mult) AS total_qty
        FROM leaf_items
        GROUP BY root_id
    )

-- 4. average of the total quantities across all packaging combinations
SELECT
    AVG(total_qty) AS avg_total_leaf_quantity
FROM totals;