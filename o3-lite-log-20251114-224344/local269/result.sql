WITH RECURSIVE
/* 1. packaging that act as TOP-LEVEL “final” combinations:
      – they appear as a parent (packaging_id)
      – but are NEVER themselves contained in some other pack */
roots AS (
    SELECT DISTINCT pr.packaging_id AS root_id
    FROM packaging_relations pr
    WHERE pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),

/* 2. Recursively explode every root pack down to leaf packs,
      multiplying the quantities along the way                        */
pack_tree(root_id , leaf_id , qty) AS (
    -- first level: direct children of each root pack
    SELECT pr.packaging_id     AS root_id,
           pr.contains_id      AS leaf_id,
           pr.qty * 1.0        AS qty
    FROM   packaging_relations pr
    WHERE  pr.packaging_id IN (SELECT root_id FROM roots)

    UNION ALL

    -- deeper levels: keep expanding while multiplying quantities
    SELECT pt.root_id,
           pr.contains_id      AS leaf_id,
           pt.qty * pr.qty     AS qty
    FROM   pack_tree AS pt
    JOIN   packaging_relations pr
           ON pr.packaging_id = pt.leaf_id
),

/* 3. Identify leaf-level packs (those that never act as a parent) */
leaf_packs AS (
    SELECT id
    FROM   packaging
    WHERE  id NOT IN (SELECT DISTINCT packaging_id FROM packaging_relations)
),

/* 4. For each root pack, sum quantities of its leaf components    */
root_totals AS (
    SELECT  pt.root_id               AS packaging_id,
            SUM(pt.qty)              AS total_leaf_qty
    FROM    pack_tree pt
    WHERE   pt.leaf_id IN (SELECT id FROM leaf_packs)
    GROUP BY pt.root_id
)

/* 5. Average of total leaf quantities across all final packs */
SELECT ROUND(AVG(total_leaf_qty), 4) AS average_total_quantity
FROM   root_totals;