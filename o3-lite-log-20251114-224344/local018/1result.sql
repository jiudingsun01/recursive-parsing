WITH collisions_year AS (
    SELECT 
        c."pcf_violation_category",
        ci."db_year"
    FROM "collisions" AS c
    JOIN "case_ids"  AS ci
      ON ci."case_id" = c."case_id"
    WHERE ci."db_year" IN (2011, 2021)
),
top_category AS (
    -- Find the most common primary collision-factor violation category in 2021
    SELECT 
        cy."pcf_violation_category"
    FROM collisions_year AS cy
    WHERE cy."db_year" = 2021
    GROUP BY cy."pcf_violation_category"
    ORDER BY COUNT(*) DESC
    LIMIT 1
),
year_counts AS (
    -- Count total incidents and those of the top 2021 category for 2011 & 2021
    SELECT 
        cy."db_year",
        COUNT(*)                                            AS total_incidents,
        SUM(CASE 
                WHEN cy."pcf_violation_category" = (SELECT "pcf_violation_category" FROM top_category) 
                THEN 1 ELSE 0 
            END)                                           AS category_incidents
    FROM collisions_year AS cy
    GROUP BY cy."db_year"
),
shares AS (
    -- Compute the share (percentage) of that category in each year
    SELECT 
        "db_year",
        (category_incidents * 100.0) / total_incidents AS share_percentage
    FROM year_counts
)
-- Difference in share (percentage-point decrease) from 2011 to 2021
SELECT 
    ROUND(
        (SELECT share_percentage FROM shares WHERE db_year = 2011) -
        (SELECT share_percentage FROM shares WHERE db_year = 2021)
    , 4) AS percentage_point_decrease;