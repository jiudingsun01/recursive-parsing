WITH RECURSIVE
-- 1. Top-level containers are those never listed as a “contains_id”
top_containers AS (
    SELECT DISTINCT pr.packaging_id AS top_id
    FROM packaging_relations pr
    WHERE pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),

-- 2. Walk the hierarchy, multiplying the quantities along every path
parts(top_id, item_id, qty) AS (
    -- direct children of each top-level container
    SELECT
        pr.packaging_id  AS top_id,
        pr.contains_id   AS item_id,
        pr.qty           AS qty
    FROM packaging_relations pr
    WHERE pr.packaging_id IN (SELECT top_id FROM top_containers)

    UNION ALL

    -- recurse to pick up deeper levels
    SELECT
        p.top_id,
        pr.contains_id,
        p.qty * pr.qty   -- accumulate quantity through the path
    FROM parts p
    JOIN packaging_relations pr
         ON pr.packaging_id = p.item_id
),

-- 3. Total quantity of every item inside each top-level container
totals AS (
    SELECT
        top_id,
        item_id,
        SUM(qty) AS total_qty
    FROM parts
    GROUP BY top_id, item_id
    HAVING SUM(qty) > 500            -- only want items whose quantity exceeds 500
)

-- 4. Return the names of the qualifying containers and their items
SELECT
    pc.name AS container_name,
    pi.name AS item_name
FROM totals
JOIN packaging pc ON pc.id = totals.top_id
JOIN packaging pi ON pi.id = totals.item_id
ORDER BY pc.name, pi.name;