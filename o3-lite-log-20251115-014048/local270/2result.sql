WITH RECURSIVE
-- 1.  Build the full “contains” hierarchy with cumulative quantities
cte(path_root, item_id, qty) AS (
    /* direct children */
    SELECT
        pr.packaging_id      AS path_root,
        pr.contains_id       AS item_id,
        pr.qty               AS qty
    FROM packaging_relations AS pr

    UNION ALL

    /* walk further down the hierarchy, multiplying quantities */
    SELECT
        cte.path_root,
        pr.contains_id,
        cte.qty * pr.qty
    FROM cte
    JOIN packaging_relations AS pr
          ON pr.packaging_id = cte.item_id
),
-- 2.  Identify top-level packaging (never contained inside another one)
top_level AS (
    SELECT DISTINCT packaging_id
    FROM packaging_relations
    WHERE packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),
-- 3.  Sum total quantities of every item that each top-level pack finally contains
totals AS (
    SELECT
        cte.path_root  AS container_id,
        cte.item_id    AS item_id,
        SUM(cte.qty)   AS total_qty
    FROM cte
    WHERE cte.path_root IN (SELECT packaging_id FROM top_level)
    GROUP BY cte.path_root, cte.item_id
)
-- 4.  Pick only those (container,item) pairs where accumulated quantity > 500
SELECT
    pc.name AS container_name,
    pi.name AS item_name,
    totals.total_qty
FROM totals
JOIN packaging AS pc ON pc.id = totals.container_id
JOIN packaging AS pi ON pi.id = totals.item_id
WHERE totals.total_qty > 500
ORDER BY pc.name, pi.name;