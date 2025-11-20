WITH
/* 1.  Packaging that is a parent (has components)
       and is NOT itself a component inside another package → “final” combinations */
final_packages AS (
    SELECT DISTINCT pr1.packaging_id   AS root_id
    FROM   packaging_relations pr1
    LEFT   JOIN packaging_relations pr2
           ON pr2.contains_id = pr1.packaging_id
    WHERE  pr2.packaging_id IS NULL          -- not contained in any other package
),

/* 2.  Recursively explode every final package down to all its components,
       multiplying the quantities along the way                                     */
recursion AS (
    -- level-0 : direct children of each final package
    SELECT  pr.packaging_id        AS root_id,
            pr.contains_id         AS part_id,
            pr.qty                 AS qty_mult
    FROM    packaging_relations pr
    JOIN    final_packages fp
           ON fp.root_id = pr.packaging_id
    
    UNION ALL
    
    -- deeper levels : keep multiplying the quantities
    SELECT  r.root_id,
            pr.contains_id,
            r.qty_mult * pr.qty    AS qty_mult
    FROM    recursion r
    JOIN    packaging_relations pr
           ON pr.packaging_id = r.part_id
),

/* 3.  Keep only the leaf-level parts (those that are never parents themselves) */
leaf_parts AS (
    SELECT  r.root_id,
            r.part_id,
            r.qty_mult              AS leaf_qty
    FROM    recursion r
    LEFT    JOIN packaging_relations nxt
             ON nxt.packaging_id = r.part_id
    WHERE   nxt.packaging_id IS NULL          -- no further children → leaf
),

/* 4.  Total leaf quantities per final package */
totals_per_package AS (
    SELECT  root_id,
            SUM(leaf_qty) AS total_leaf_qty
    FROM    leaf_parts
    GROUP BY root_id
)

/* 5.  Average of those totals */
SELECT ROUND(AVG(total_leaf_qty), 4) AS avg_total_quantity
FROM   totals_per_package;