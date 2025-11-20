WITH RECURSIVE
/* 1. Root packages = packages that are NOT themselves contained in any other package
      (i.e. final sellable packaging combinations)                               */
roots AS (
    SELECT DISTINCT pr."packaging_id"
    FROM "packaging_relations" pr
    WHERE pr."packaging_id" NOT IN (SELECT "contains_id" FROM "packaging_relations")
),

/* 2. Recursively break every root package down to its ultimate (leaf) items.
      qty_mult keeps the multiplied quantity along the path.                     */
rec(packaging_id, leaf_id, qty_mult) AS (
    -- first level: direct children of each root package
    SELECT 
        r."packaging_id",
        pr."contains_id"           AS leaf_id,
        pr."qty" * 1.0             AS qty_mult          -- cast to real for avg calculation
    FROM roots r
    JOIN "packaging_relations" pr
          ON pr."packaging_id" = r."packaging_id"
    
    UNION ALL
    
    -- deeper levels: keep multiplying the quantities down the hierarchy
    SELECT 
        rec."packaging_id",
        pr."contains_id"           AS leaf_id,
        rec."qty_mult" * pr."qty"  AS qty_mult
    FROM rec
    JOIN "packaging_relations" pr
          ON pr."packaging_id" = rec."leaf_id"
),

/* 3. Keep only rows that have reached a leaf item 
      (an item that does NOT itself contain anything).                           */
leaf_expansion AS (
    SELECT 
        r."packaging_id",
        r."leaf_id",
        r."qty_mult"
    FROM rec r
    LEFT JOIN "packaging_relations" nxt
           ON nxt."packaging_id" = r."leaf_id"
    WHERE nxt."packaging_id" IS NULL          -- true leaves
),

/* 4. Total leaf quantities per final packaging combination                      */
totals AS (
    SELECT 
        "packaging_id",
        SUM("qty_mult") AS total_qty
    FROM leaf_expansion
    GROUP BY "packaging_id"
)

/* 5. Average of these total quantities                                           */
SELECT AVG(total_qty) AS average_total_quantity
FROM totals;