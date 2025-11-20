WITH res_year AS (
    SELECT 
        ra.year,
        re.driver_id,
        re.constructor_id,
        re.points
    FROM results AS re
    JOIN races  AS ra ON ra.race_id = re.race_id
),
driver_totals AS (
    SELECT 
        year,
        driver_id,
        SUM(points) AS driver_points
    FROM res_year
    GROUP BY year, driver_id
),
max_driver AS (
    SELECT 
        year,
        MAX(driver_points) AS max_driver_points
    FROM driver_totals
    GROUP BY year
),
constructor_totals AS (
    SELECT 
        year,
        constructor_id,
        SUM(points) AS constructor_points
    FROM res_year
    GROUP BY year, constructor_id
),
max_constructor AS (
    SELECT 
        year,
        MAX(constructor_points) AS max_constructor_points
    FROM constructor_totals
    GROUP BY year
),
yearly_combined AS (
    SELECT 
        d.year,
        d.max_driver_points + c.max_constructor_points AS total_max_points
    FROM max_driver d
    JOIN max_constructor c USING (year)
)
SELECT 
    year,
    ROUND(total_max_points, 4) AS total_max_points
FROM yearly_combined
ORDER BY total_max_points ASC, year
LIMIT 3;