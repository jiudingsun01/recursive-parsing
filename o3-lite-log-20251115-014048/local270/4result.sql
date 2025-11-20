WITH RECURSIVE
-- 1.  Top-level containers = packaging that are never found in the
--     “contains_id” column (i.e. not packed inside any other package)
top_containers AS (
    SELECT  p.id   AS container_id,
            p.name AS container_name
    FROM    packaging AS p
    WHERE   p.id NOT IN (SELECT contains_id FROM packaging_relations)
),

-- 2.  Walk through the hierarchy, multiplying the quantities
--     along the way to find how many of each nested item a
--     top-level container finally holds.
cte(container_id, container_name, item_id, qty_total) AS (
        -- Anchor step: direct children of the top-level containers
        SELECT  tc.container_id,
                tc.container_name,
                pr.contains_id            AS item_id,
                pr.qty                    AS qty_total
        FROM    top_containers AS tc
        JOIN    packaging_relations AS pr
                  ON pr.packaging_id = tc.container_id

        UNION ALL
        -- Recursive step: keep descending while multiplying quantities
        SELECT  cte.container_id,
                cte.container_name,
                pr.contains_id,
                cte.qty_total * pr.qty
        FROM    cte
        JOIN    packaging_relations AS pr
                  ON pr.packaging_id = cte.item_id
)

-- 3.  Sum quantities per (container, item) and return those > 500
SELECT  tc.container_name  AS top_level_container,
        p.name             AS contained_item,
        SUM(cte.qty_total) AS total_quantity
FROM        cte
JOIN        packaging AS p   ON p.id = cte.item_id
JOIN        top_containers tc ON tc.container_id = cte.container_id
GROUP BY    tc.container_name, p.name
HAVING      total_quantity > 500
ORDER BY    tc.container_name, p.name;