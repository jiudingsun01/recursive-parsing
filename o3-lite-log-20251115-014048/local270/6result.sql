WITH RECURSIVE
/* 1. Direct relations: which package contains which, and in what quantity */
rel AS (
    SELECT 
        "packaging_id"  AS parent_id,
        "contains_id"   AS child_id,
        qty             AS multiplier
    FROM   "packaging_relations"
),

/* 2. Packages that ever appear as a child (hence are not top-level) */
child_list AS (
    SELECT DISTINCT child_id FROM rel
),

/* 3. Top-level containers: those never found as a child in any relation */
top_containers AS (
    SELECT DISTINCT parent_id AS top_id
    FROM   rel
    WHERE  parent_id NOT IN (SELECT child_id FROM child_list)
),

/* 4. Walk the hierarchy, multiplying quantities along each path */
cte(top_id, item_id, total_qty) AS (
    /* base: direct children of every top-level container */
    SELECT 
        r.parent_id  AS top_id,
        r.child_id   AS item_id,
        r.multiplier AS total_qty
    FROM   rel r
    WHERE  r.parent_id IN (SELECT top_id FROM top_containers)

    UNION ALL

    /* recursive: go one level deeper and multiply quantities */
    SELECT
        c.top_id,
        r.child_id,
        c.total_qty * r.multiplier
    FROM   cte c
    JOIN   rel r
      ON   r.parent_id = c.item_id         -- follow the chain downward
)

/* 5. Aggregate totals and keep items whose accumulated quantity > 500 */
SELECT  
    pc.name AS container_name,
    pi.name AS item_name
FROM (
    SELECT 
        top_id,
        item_id,
        SUM(total_qty) AS accumulated_qty
    FROM   cte
    GROUP BY top_id, item_id
    HAVING SUM(total_qty) > 500
) q
JOIN "packaging" pc ON pc.id = q.top_id
JOIN "packaging" pi ON pi.id = q.item_id
ORDER BY pc.name, pi.name;