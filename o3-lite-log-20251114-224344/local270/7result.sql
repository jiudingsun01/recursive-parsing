WITH RECURSIVE
----------------------------------------------------------------
-- 1.  Identify the “top-level” packages : they appear as
--     a container (packaging_id) but never as a contained item
----------------------------------------------------------------
top_level AS (
    SELECT DISTINCT pr.packaging_id AS root_id
    FROM   packaging_relations AS pr
    WHERE  pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),
----------------------------------------------------------------
-- 2.  Walk down the hierarchy, multiplying the quantities found
----------------------------------------------------------------
pkg_tree(root_id , item_id , qty) AS (
        -- start with the direct children of every top-level package
        SELECT pr.packaging_id      AS root_id,
               pr.contains_id       AS item_id,
               CAST(pr.qty AS REAL) AS qty
        FROM   packaging_relations AS pr
        JOIN   top_level           AS tl
               ON tl.root_id = pr.packaging_id

    UNION ALL

        -- recurse to include deeper levels, multiplying the quantities
        SELECT pt.root_id,
               pr.contains_id,
               pt.qty * pr.qty
        FROM   pkg_tree            AS pt
        JOIN   packaging_relations AS pr
               ON pr.packaging_id = pt.item_id
),
----------------------------------------------------------------
-- 3.  Sum total quantities per (top-level container , item)
----------------------------------------------------------------
totals AS (
    SELECT  root_id,
            item_id,
            SUM(qty) AS total_qty
    FROM    pkg_tree
    GROUP BY root_id, item_id
    HAVING  total_qty > 500          -- only those exceeding 500 units
)

----------------------------------------------------------------
-- 4.  Return names of qualifying containers and their items
----------------------------------------------------------------
SELECT  pc.name  AS container_name,
        pi.name  AS item_name
FROM    totals
JOIN    packaging AS pc ON pc.id = totals.root_id
JOIN    packaging AS pi ON pi.id = totals.item_id
ORDER BY pc.name , pi.name;