WITH RECURSIVE
/* 1. find top-level containers: those that never appear as a component            */
top_containers AS (
    SELECT DISTINCT pr.packaging_id      AS top_id
    FROM   packaging_relations pr
    WHERE  pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),
/* 2. explode each top-level container through all nested levels,                  */
/*    multiplying the quantities along the way                                     */
bom (top_id, item_id, qty_multiplier) AS (
    /* direct components of the top-level container */
    SELECT pr.packaging_id,
           pr.contains_id,
           pr.qty
    FROM   packaging_relations pr
    JOIN   top_containers tc
           ON tc.top_id = pr.packaging_id
    UNION ALL
    /* recursive step: dive deeper in the hierarchy */
    SELECT b.top_id,
           pr.contains_id,
           b.qty_multiplier * pr.qty
    FROM   bom b
    JOIN   packaging_relations pr
           ON pr.packaging_id = b.item_id
)
/* 3. aggregate the exploded rows and keep only items whose total exceeds 500      */
SELECT  pc.name  AS container_name,
        pi.name  AS item_name
FROM   (
        SELECT  top_id,
                item_id,
                SUM(qty_multiplier) AS total_qty
        FROM    bom
        GROUP BY top_id, item_id
        HAVING  total_qty > 500
       ) AS big
JOIN   packaging pc ON pc.id = big.top_id
JOIN   packaging pi ON pi.id = big.item_id
ORDER  BY pc.name, pi.name;