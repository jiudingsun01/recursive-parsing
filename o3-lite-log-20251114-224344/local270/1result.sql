WITH RECURSIVE
/* 1.  Top-level containers: those that do NOT appear as “contains_id” anywhere   */
top_containers AS (
    SELECT DISTINCT pr.packaging_id     AS top_id
    FROM   packaging_relations pr
    WHERE  pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations)
),

/* 2.  Walk the hierarchy and accumulate the multiplied quantities               */
hierarchy AS (
    /* base level – direct children of top-level containers */
    SELECT pr.packaging_id              AS top_id,
           pr.contains_id               AS item_id,
           pr.qty                       AS qty_total
    FROM   packaging_relations pr
    WHERE  pr.packaging_id IN (SELECT top_id FROM top_containers)

    UNION ALL

    /* recursive step – dive deeper, multiplying the quantities on the way */
    SELECT h.top_id                     AS top_id,
           pr.contains_id               AS item_id,
           h.qty_total * pr.qty         AS qty_total
    FROM   hierarchy        h
    JOIN   packaging_relations pr
           ON pr.packaging_id = h.item_id
),

/* 3.  Sum up the quantities per (top_container , item)                          */
totals AS (
    SELECT  h.top_id,
            h.item_id,
            SUM(h.qty_total) AS total_qty
    FROM    hierarchy h
    GROUP BY h.top_id,
             h.item_id
)

/* 4.  Final selection – only leaves (items that themselves contain nothing)     */
SELECT  tc.name   AS top_container,
        it.name   AS item,
        t.total_qty
FROM    totals t
JOIN    packaging tc  ON tc.id = t.top_id
JOIN    packaging it  ON it.id = t.item_id
WHERE   t.total_qty > 500
  AND   t.item_id NOT IN (SELECT DISTINCT packaging_id FROM packaging_relations)
ORDER BY tc.name,
         it.name;