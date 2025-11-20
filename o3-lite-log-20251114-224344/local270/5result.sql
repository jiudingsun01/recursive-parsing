WITH RECURSIVE
-- 1. Top-level packaging: those never listed as a “contains_id”
top_level AS (
    SELECT id   AS top_id,
           name AS top_name
    FROM   packaging
    WHERE  id NOT IN (SELECT contains_id FROM packaging_relations)
),

-- 2. Walk the packaging hierarchy, multiplying quantities down the path
hierarchy(top_id, item_id, qty) AS (
    -- direct children of every top-level container
    SELECT pr.packaging_id      AS top_id,
           pr.contains_id       AS item_id,
           pr.qty               AS qty
    FROM   packaging_relations pr
    JOIN   top_level tl
           ON tl.top_id = pr.packaging_id

    UNION ALL

    -- recurse deeper
    SELECT h.top_id,
           pr.contains_id,
           h.qty * pr.qty       -- accumulate quantity
    FROM   hierarchy h
    JOIN   packaging_relations pr
           ON pr.packaging_id = h.item_id
),

-- 3. Aggregate total quantity of each item per top-level container
agg AS (
    SELECT top_id,
           item_id,
           SUM(qty) AS total_qty
    FROM   hierarchy
    GROUP BY top_id, item_id
)

-- 4. Return container / item pairs whose total quantity > 500
SELECT
       tl.top_name  AS container_name,
       p.name       AS item_name
FROM   agg  a
JOIN   top_level tl ON tl.top_id = a.top_id
JOIN   packaging p  ON p.id      = a.item_id
WHERE  a.total_qty > 500
ORDER  BY container_name,
          item_name;