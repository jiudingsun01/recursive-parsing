WITH results_50s AS (
    SELECT 
        r.driver_id,
        ra.year,
        ra.round,
        r.constructor_id
    FROM results r
    JOIN races ra ON ra.race_id = r.race_id
    WHERE ra.year BETWEEN 1950 AND 1959
),
driver_season AS (
    SELECT
        driver_id,
        year,
        COUNT(DISTINCT round)      AS race_count,
        MIN(round)                 AS first_round,
        MAX(round)                 AS last_round
    FROM results_50s
    GROUP BY driver_id, year
    HAVING race_count >= 2
),
first_constructor AS (
    SELECT 
        ds.driver_id,
        ds.year,
        r.constructor_id AS first_constructor_id
    FROM driver_season ds
    JOIN results_50s r
         ON r.driver_id = ds.driver_id
        AND r.year      = ds.year
        AND r.round     = ds.first_round
),
last_constructor AS (
    SELECT 
        ds.driver_id,
        ds.year,
        r.constructor_id AS last_constructor_id
    FROM driver_season ds
    JOIN results_50s r
         ON r.driver_id = ds.driver_id
        AND r.year      = ds.year
        AND r.round     = ds.last_round
),
qualified_seasons AS (
    SELECT 
        f.driver_id,
        f.year
    FROM first_constructor f
    JOIN last_constructor l
         ON l.driver_id = f.driver_id
        AND l.year      = f.year
    WHERE f.first_constructor_id = l.last_constructor_id
)
SELECT DISTINCT 
       d.forename || ' ' || d.surname AS driver_name
FROM qualified_seasons qs
JOIN drivers d ON d.driver_id = qs.driver_id
ORDER BY driver_name;