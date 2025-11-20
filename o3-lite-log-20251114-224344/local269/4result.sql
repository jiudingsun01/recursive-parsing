WITH
-- 1. Identify all packages that are NEVER inside another package = top-level (final) packages
roots AS (
    SELECT DISTINCT pr.packaging_id
    FROM packaging_relations pr
    WHERE pr.packaging_id NOT IN (SELECT contains_id FROM packaging_relations WHERE contains_id IS NOT NULL)
),

-- 2. Recursively expand every root package down to its leaf components
rec AS (
    -- start with the direct children of every root package
    SELECT
        pr.packaging_id        AS root_id,
        pr.contains_id         AS item_id,
        pr.qty                 AS qty_total
    FROM packaging_relations AS pr
    WHERE pr.packaging_id IN (SELECT packaging_id FROM roots)

    UNION ALL

    -- keep expanding while the current item itself contains other items
    SELECT
        r.root_id,
        pr.contains_id,
        r.qty_total * pr.qty   AS qty_total
    FROM rec AS r
    JOIN packaging_relations AS pr
         ON pr.packaging_id = r.item_id
),

-- 3. Keep only the leaf-level items (those that never act as a container)
leaf_totals AS (
    SELECT
        root_id,
        SUM(qty_total) AS total_leaf_qty
    FROM rec
    WHERE item_id NOT IN (SELECT DISTINCT packaging_id FROM packaging_relations)
    GROUP BY root_id
)

-- 4. Average the total leaf quantities over all final packaging combinations
SELECT
    ROUND(AVG(total_leaf_qty),4) AS average_total_quantity
FROM leaf_totals;