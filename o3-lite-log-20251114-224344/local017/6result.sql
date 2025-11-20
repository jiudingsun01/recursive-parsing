WITH collision_year AS (
    SELECT 
        ci."db_year"  AS year,
        co."pcf_violation_category" AS category
    FROM "collisions"  co
    JOIN "case_ids"    ci ON ci."case_id" = co."case_id"
    WHERE co."pcf_violation_category" IS NOT NULL
),
category_count AS (
    SELECT
        year,
        category,
        COUNT(*) AS cnt,
        ROW_NUMBER() OVER (
            PARTITION BY year 
            ORDER BY COUNT(*) DESC, category
        ) AS rk
    FROM collision_year
    GROUP BY year, category
),
top2 AS (
    SELECT
        year,
        MAX(CASE WHEN rk = 1 THEN category END) AS top1,
        MAX(CASE WHEN rk = 2 THEN category END) AS top2
    FROM category_count
    WHERE rk <= 2
    GROUP BY year
),
pair_occurrences AS (
    SELECT 
        top1, 
        top2, 
        COUNT(*) AS years_with_pair
    FROM top2
    GROUP BY top1, top2
),
unique_pair_years AS (
    SELECT 
        t.year
    FROM top2 t
    JOIN pair_occurrences p
      ON t.top1 = p.top1 
     AND t.top2 = p.top2
    WHERE p.years_with_pair = 1
)
SELECT DISTINCT year
FROM unique_pair_years
ORDER BY year;