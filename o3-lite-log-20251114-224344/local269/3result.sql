WITH RECURSIVE
-- Expand every packaging_id down to its most granular (leaf) items
expansion(root_id, leaf_id, qty) AS (
    -- start with the direct children
    SELECT
        pr.packaging_id      AS root_id,
        pr.contains_id       AS leaf_id,
        pr.qty               AS qty
    FROM packaging_relations pr
    
    UNION ALL
    
    -- keep expanding while the current leaf is itself a container
    SELECT
        e.root_id,
        pr.contains_id,
        e.qty * pr.qty       -- multiply quantities along the path
    FROM expansion e
    JOIN packaging_relations pr
      ON pr.packaging_id = e.leaf_id
),

-- keep only the true leaf items (those that are never a packaging_id)
leaf_quantities AS (
    SELECT
        root_id,
        SUM(qty) AS total_qty
    FROM expansion
    WHERE leaf_id NOT IN (SELECT DISTINCT packaging_id FROM packaging_relations)
    GROUP BY root_id
),

-- consider only “final” packaging combinations (not themselves contained in another)
final_packs AS (
    SELECT lq.*
    FROM leaf_quantities lq
    LEFT JOIN packaging_relations pr
           ON lq.root_id = pr.contains_id
    WHERE pr.contains_id IS NULL      -- roots that are not inside any other package
)

-- average of the total leaf-level quantities across those final packs
SELECT ROUND(AVG(total_qty), 4) AS avg_total_leaf_qty
FROM   final_packs;