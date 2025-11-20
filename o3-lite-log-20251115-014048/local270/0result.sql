WITH RECURSIVE
/* 1.  Top-level containers are packaging IDs that never
        appear as a “contains_id” (i.e. are not themselves
        packed inside some other package)                       */
top_containers AS (
    SELECT DISTINCT pr.packaging_id   AS top_id
    FROM   packaging_relations pr
    WHERE  pr.packaging_id NOT IN (SELECT contains_id
                                   FROM   packaging_relations
                                   WHERE  contains_id IS NOT NULL)
),

/* 2.  Walk through every level of the packaging hierarchy,
        multiplying the quantities along the path              */
r AS (
    -- first level below each top-level container
    SELECT  pr.packaging_id              AS top_id,
            pr.contains_id               AS item_id,
            pr.qty                       AS tot_qty
    FROM    packaging_relations pr
    JOIN    top_containers tc
           ON tc.top_id = pr.packaging_id

    UNION ALL

    -- deeper levels
    SELECT  r.top_id                     AS top_id,
            pr.contains_id               AS item_id,
            r.tot_qty * pr.qty           AS tot_qty
    FROM    r
    JOIN    packaging_relations pr
           ON pr.packaging_id = r.item_id
),

/* 3.  Sum up total quantities of every item inside each
        top-level container (after expanding all levels)       */
totals AS (
    SELECT  top_id,
            item_id,
            SUM(tot_qty) AS total_qty
    FROM    r
    GROUP BY top_id, item_id
),

/* 4.  Keep only those item totals that exceed 500             */
big_items AS (
    SELECT  top_id,
            item_id
    FROM    totals
    WHERE   total_qty > 500
)

/* 5.  Return the names of the top-level containers together
        with the names of the items that exceed 500 units      */
SELECT      tc_pkg.name  AS container_name,
            COALESCE(itm_pkg.name, itm_prod.name) AS item_name
FROM        big_items bi
JOIN        packaging      AS tc_pkg  ON tc_pkg.id = bi.top_id
LEFT JOIN   packaging      AS itm_pkg ON itm_pkg.id = bi.item_id
LEFT JOIN   products       AS itm_prod ON itm_prod.id = bi.item_id
ORDER BY    container_name,
            item_name;