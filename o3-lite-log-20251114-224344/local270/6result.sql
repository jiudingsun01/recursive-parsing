WITH RECURSIVE
/* 1. Top-level containers: appear as packaging_id but never as contains_id */
top_containers AS (
    SELECT DISTINCT pr.packaging_id AS container_id
    FROM packaging_relations pr
    WHERE pr.packaging_id NOT IN (
        SELECT contains_id FROM packaging_relations WHERE contains_id IS NOT NULL
    )
),

/* 2. Recursive expansion of all nested contents, multiplying quantities */
contents(container_id, item_id, qty) AS (
      /* base level: direct children of any container (top-level or not) */
      SELECT pr.packaging_id,
             pr.contains_id,
             pr.qty * 1.0
      FROM   packaging_relations pr

      UNION ALL
      
      /* recurse: if an item is itself a container, go deeper */
      SELECT c.container_id,
             pr.contains_id,
             c.qty * pr.qty
      FROM   contents c
      JOIN   packaging_relations pr
            ON pr.packaging_id = c.item_id
),

/* 3. Total quantity per (top-level container , item) */
total_per_item AS (
    SELECT c.container_id,
           c.item_id,
           SUM(c.qty) AS total_qty
    FROM   contents c
    WHERE  c.container_id IN (SELECT container_id FROM top_containers)
    GROUP BY c.container_id, c.item_id
)

/* 4. Containers that hold any item with total quantity > 500 */
SELECT  pc.name                              AS container_name,
        COALESCE(pp.name, prd.name)          AS item_name
FROM     total_per_item t
JOIN     packaging pc      ON pc.id  = t.container_id
LEFT JOIN packaging pp     ON pp.id  = t.item_id      -- item is a packaging
LEFT JOIN products  prd    ON prd.id = t.item_id      -- or a product
WHERE    t.total_qty > 500
ORDER BY pc.name, item_name;