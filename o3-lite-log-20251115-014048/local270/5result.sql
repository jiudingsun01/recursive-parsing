WITH RECURSIVE
-- 1)  top-level containers: those never listed as “contains_id”
top_containers AS (
    SELECT p.id   AS container_id,
           p.name AS container_name
    FROM   packaging AS p
    WHERE  NOT EXISTS (SELECT 1
                       FROM   packaging_relations AS pr
                       WHERE  pr.contains_id = p.id)
),

-- 2)  Traverse the hierarchy, accumulating quantities
rec AS (
    -- seed rows: direct children of each top-level container
    SELECT  tc.container_id      AS root_id,
            pr.contains_id       AS item_id,
            pr.qty               AS quantity
    FROM    top_containers tc
    JOIN    packaging_relations pr
           ON pr.packaging_id = tc.container_id

    UNION ALL
    -- recursive step: go deeper
    SELECT  r.root_id,
            pr.contains_id,
            r.quantity * pr.qty  -- multiply quantities through levels
    FROM    rec r
    JOIN    packaging_relations pr
           ON pr.packaging_id = r.item_id
)

-- 3)  Aggregate and filter items whose total qty > 500 per top-level container
SELECT      c.name  AS top_level_container,
            i.name  AS contained_item,
            SUM(r.quantity) AS total_quantity
FROM        rec r
JOIN        packaging c ON c.id = r.root_id
JOIN        packaging i ON i.id = r.item_id
GROUP BY    r.root_id,
            r.item_id
HAVING      SUM(r.quantity) > 500
ORDER BY    top_level_container,
            contained_item;