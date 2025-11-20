WITH RECURSIVE
/* 1. Find “top-level” packages: those that never appear as a contained item */
top_containers AS (
    SELECT DISTINCT pr.packaging_id   AS container_id
    FROM   packaging_relations pr
    LEFT   JOIN packaging_relations pr2
           ON pr.packaging_id = pr2.contains_id
    WHERE  pr2.contains_id IS NULL
),

/* 2. Walk the hierarchy, multiplying the quantities on the way down      */
hierarchy AS (
    /* seed – direct children of the top-level containers */
    SELECT
        pr.packaging_id      AS container_id,
        pr.contains_id       AS item_id,
        CAST(pr.qty AS REAL) AS qty
    FROM   packaging_relations pr
    JOIN   top_containers t
           ON t.container_id = pr.packaging_id

    UNION ALL

    /* recursive part – dig deeper and multiply quantities */
    SELECT
        h.container_id,
        pr.contains_id,
        h.qty * pr.qty
    FROM   hierarchy h
    JOIN   packaging_relations pr
           ON pr.packaging_id = h.item_id
),

/* 3. Aggregate the quantities per (top-level container, item) pair       */
totals AS (
    SELECT
        container_id,
        item_id,
        SUM(qty) AS total_qty
    FROM   hierarchy
    GROUP  BY container_id, item_id
    HAVING total_qty > 500            -- keep only items exceeding 500
)

/* 4. Return the required names                                           */
SELECT
    pc.name AS container_name,
    pi.name AS item_name
FROM   totals          t
JOIN   packaging pc ON pc.id = t.container_id
JOIN   packaging pi ON pi.id = t.item_id
ORDER  BY container_name, item_name;