WITH RECURSIVE
-- 1. Top-level containers: appear as parent but never as a child
roots AS (
    SELECT p.id   AS root_id,
           p.name AS root_name
    FROM   packaging p
    WHERE  p.id IN (SELECT packaging_id FROM packaging_relations)
      AND  p.id NOT IN (SELECT contains_id FROM packaging_relations)
),

-- 2. Walk down every level of the hierarchy, multiplying quantities
pack_tree(root_id, root_name, item_id, qty) AS (
    -- start with the first level below every root container
    SELECT r.root_id,
           r.root_name,
           pr.contains_id        AS item_id,
           pr.qty * 1.0          AS qty
    FROM   roots r
    JOIN   packaging_relations pr
           ON pr.packaging_id = r.root_id
    
    UNION ALL
    
    -- keep descending while multiplying the quantities
    SELECT pt.root_id,
           pt.root_name,
           pr.contains_id,
           pt.qty * pr.qty
    FROM   pack_tree        AS pt
    JOIN   packaging_relations pr
           ON pr.packaging_id = pt.item_id
),

-- 3. Total quantity of every (possibly deepest) item within each root
totals AS (
    SELECT  root_id,
            root_name,
            item_id,
            SUM(qty) AS total_qty
    FROM    pack_tree
    GROUP BY root_id, item_id
)

-- 4. Return those with accumulated quantity > 500
SELECT DISTINCT
       t.root_name   AS container_name,
       p.name        AS item_name
FROM   totals t
JOIN   packaging p
       ON p.id = t.item_id
WHERE  t.total_qty > 500
ORDER  BY container_name,
          item_name;