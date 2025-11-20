WITH driver_year_points AS (
    SELECT 
        ra.year,
        re.driver_id,
        SUM(re.points) AS driver_points
    FROM results re
    JOIN races ra ON ra.race_id = re.race_id
    GROUP BY ra.year, re.driver_id
),
year_max_driver AS (
    SELECT 
        year,
        MAX(driver_points) AS max_driver_points
    FROM driver_year_points
    GROUP BY year
),
constructor_year_points AS (
    SELECT 
        ra.year,
        re.constructor_id,
        SUM(re.points) AS constructor_points
    FROM results re
    JOIN races ra ON ra.race_id = re.race_id
    GROUP BY ra.year, re.constructor_id
),
year_max_constructor AS (
    SELECT 
        year,
        MAX(constructor_points) AS max_constructor_points
    FROM constructor_year_points
    GROUP BY year
),
year_totals AS (
    SELECT 
        d.year,
        d.max_driver_points + c.max_constructor_points AS total_points
    FROM year_max_driver d
    JOIN year_max_constructor c 
      ON d.year = c.year
)
SELECT 
    year
FROM year_totals
ORDER BY total_points ASC, year
LIMIT 3;