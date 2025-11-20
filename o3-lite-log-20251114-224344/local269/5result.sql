WITH RECURSIVE
-- Expand every packaging all the way down, multiplying quantities on the way
expanded(root_id, contains_id, qty_mult) AS (
    -- direct relations (level 1)
    SELECT
        pr.packaging_id        AS root_id,
        pr.contains_id         AS contains_id,
        pr.qty                 AS qty_mult
    FROM packaging_relations pr

    UNION ALL

    -- follow any nested relations
    SELECT
        e.root_id,
        pr.contains_id,
        e.qty_mult * pr.qty
    FROM expanded e
    JOIN packaging_relations pr
      ON pr.packaging_id = e.contains_id
),

-- keep only leaf-level items (those that do not themselves contain anything)
leaf_totals AS (
    SELECT
        e.root_id,
        SUM(e.qty_mult) AS total_leaf_qty
    FROM expanded e
    LEFT JOIN packaging_relations nxt
           ON nxt.packaging_id = e.contains_id      -- does this item contain more?
    WHERE nxt.packaging_id IS NULL                  -- keep only true leaves
    GROUP BY e.root_id
)

-- final answer: average total quantity of leaf items per top-level package
SELECT ROUND(AVG(total_leaf_qty), 4) AS average_total_leaf_quantity
FROM   leaf_totals;