WITH year_counts AS (
    SELECT 
        ci.db_year AS year,
        c.pcf_violation_category AS category,
        COUNT(*) AS cnt
    FROM collisions c
    JOIN case_ids ci ON ci.case_id = c.case_id
    WHERE ci.db_year IN (2011, 2021)
    GROUP BY ci.db_year, c.pcf_violation_category
),
most_2021 AS (              -- the most common PCF violation category in 2021
    SELECT category
    FROM year_counts
    WHERE year = 2021
    ORDER BY cnt DESC
    LIMIT 1
),
total_year AS (             -- total crashes each year
    SELECT 
        ci.db_year AS year,
        COUNT(*) AS total_crashes
    FROM collisions c
    JOIN case_ids ci ON ci.case_id = c.case_id
    WHERE ci.db_year IN (2011, 2021)
    GROUP BY ci.db_year
),
category_year AS (          -- crashes for that category each year
    SELECT 
        yc.year,
        yc.cnt AS category_crashes
    FROM year_counts yc
    JOIN most_2021 m ON m.category = yc.category
),
shares AS (                 -- percentage share of that category each year
    SELECT 
        cy.year,
        (cy.category_crashes * 100.0) / ty.total_crashes AS share_pct
    FROM category_year cy
    JOIN total_year ty ON ty.year = cy.year
)
SELECT 
    ROUND(
        (SELECT share_pct FROM shares WHERE year = 2011) -
        (SELECT share_pct FROM shares WHERE year = 2021)
    , 4) AS percentage_point_decrease;