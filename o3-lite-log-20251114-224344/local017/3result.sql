WITH year_category_counts AS (
    SELECT 
        ci."db_year"            AS year,
        c."pcf_violation_category" AS category,
        COUNT(*)                AS cnt
    FROM "collisions" c
    JOIN "case_ids"  ci ON ci."case_id" = c."case_id"
    WHERE c."pcf_violation_category" IS NOT NULL
    GROUP BY ci."db_year", c."pcf_violation_category"
),
ranked AS (
    SELECT 
        year,
        category,
        cnt,
        ROW_NUMBER() OVER (PARTITION BY year ORDER BY cnt DESC) AS rn
    FROM year_category_counts
),
top_two AS (
    SELECT 
        year,
        MAX(CASE WHEN rn = 1 THEN category END) AS top1,
        MAX(CASE WHEN rn = 2 THEN category END) AS top2
    FROM ranked
    WHERE rn <= 2
    GROUP BY year
),
year_pairs AS (
    SELECT 
        year,
        (top1 || '|' || top2) AS pair
    FROM top_two
),
pair_frequencies AS (
    SELECT 
        pair,
        COUNT(*) AS pair_count
    FROM year_pairs
    GROUP BY pair
    HAVING COUNT(*) = 1          -- keep only combinations unique to a single year
)
SELECT 
    yp.year
FROM year_pairs yp
JOIN pair_frequencies pf ON yp.pair = pf.pair
ORDER BY yp.year;