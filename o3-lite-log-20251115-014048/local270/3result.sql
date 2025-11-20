WITH RECURSIVE
-- 1. Top-level containers (not contained in any other package)
top_containers AS (
    SELECT DISTINCT p.id AS top_id,
                    p.name AS top_name
    FROM packaging             AS p
    JOIN packaging_relations   AS pr  ON p.id = pr.packaging_id   -- it contains something
    WHERE p.id NOT IN (SELECT contains_id FROM packaging_relations) -- not contained by others
),
-- 2. Walk the hierarchy, calculating quantity of each item in one unit of top container
hier (top_id, item_id, qty) AS (
    -- direct children
    SELECT pr.packaging_id       AS top_id,
           pr.contains_id        AS item_id,
           pr.qty                AS qty
    FROM   packaging_relations   AS pr
    JOIN   top_containers        AS tc ON pr.packaging_id = tc.top_id
    UNION ALL
    -- recurse further down
    SELECT h.top_id,
           pr.contains_id,
           h.qty * pr.qty
    FROM   hier                  AS h
    JOIN   packaging_relations   AS pr ON pr.packaging_id = h.item_id
),
-- 3. Aggregate total quantity of every item per top container
agg AS (
    SELECT top_id,
           item_id,
           SUM(qty) AS total_qty
    FROM   hier
    GROUP BY top_id, item_id
)
-- 4. Return containers / items where total quantity > 500
SELECT  tc.top_name  AS container_name,
        p.name       AS item_name
FROM    agg
JOIN    top_containers AS tc ON tc.top_id = agg.top_id
JOIN    packaging      AS p  ON p.id       = agg.item_id
WHERE   agg.total_qty > 500
ORDER BY tc.top_name,
         p.name;