WITH collisions_by_year AS (
    SELECT 
        c."pcf_violation_category",
        ci."db_year"
    FROM "collisions" AS c
    JOIN "case_ids"  AS ci
          ON c."case_id" = ci."case_id"
),
-- 1. Find the most common PCF violation category in 2021
top_cat AS (
    SELECT 
        "pcf_violation_category" AS category
    FROM collisions_by_year
    WHERE "db_year" = 2021
    GROUP BY "pcf_violation_category"
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
-- 2. Compute, for 2011 and 2021, total crashes and crashes with that top category
year_counts AS (
    SELECT
        cby."db_year",
        SUM(CASE WHEN cby."pcf_violation_category" = tc.category THEN 1 ELSE 0 END) AS cat_crashes,
        COUNT(*) AS total_crashes
    FROM collisions_by_year AS cby
    CROSS JOIN top_cat AS tc
    WHERE cby."db_year" IN (2011, 2021)
    GROUP BY cby."db_year"
),
-- 3. Turn counts into percentages for each year
year_percent AS (
    SELECT
        "db_year",
        (100.0 * cat_crashes) / total_crashes AS pct_share
    FROM year_counts
)
-- 4. Calculate percentage-point decrease from 2011 to 2021
SELECT 
    ROUND(
        (SELECT pct_share FROM year_percent WHERE db_year = 2011)
      - (SELECT pct_share FROM year_percent WHERE db_year = 2021)
    , 4) AS percentage_point_decrease;