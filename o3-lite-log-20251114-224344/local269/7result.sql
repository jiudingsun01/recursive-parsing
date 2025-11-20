WITH RECURSIVE
-- all “parent” packages that contain something
roots AS (
    SELECT DISTINCT packaging_id
    FROM packaging_relations
),

-- expand each package down to its deepest (leaf) components,
-- multiplying the quantities along the way
expand AS (
    -- seed: direct children
    SELECT
        pr.packaging_id        AS root_id,
        pr.contains_id         AS child_id,
        pr.qty                 AS qty_path
    FROM packaging_relations pr
    
    UNION ALL
    
    -- recursive step: keep expanding while the current child is itself a package
    SELECT
        e.root_id,
        pr.contains_id,
        e.qty_path * pr.qty    -- multiply quantities along the path
    FROM expand e
    JOIN packaging_relations pr
      ON pr.packaging_id = e.child_id
),

-- sum only the quantities of the true leaf-level items for each root package
leaf_totals AS (
    SELECT
        root_id,
        SUM(qty_path) AS total_qty
    FROM expand
    WHERE child_id NOT IN (SELECT DISTINCT packaging_id FROM packaging_relations)  -- leaf check
    GROUP BY root_id
)

-- final answer: average total quantity per final package
SELECT ROUND(AVG(total_qty), 4) AS avg_total_quantity
FROM leaf_totals;