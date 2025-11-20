WITH driver_year_points AS (
    SELECT
        ra.year,
        res.driver_id,
        SUM(res.points) AS driver_points
    FROM results AS res
    JOIN races  AS ra ON ra.race_id = res.race_id
    GROUP BY ra.year, res.driver_id
),
max_driver_year AS (
    SELECT
        year,
        MAX(driver_points) AS max_driver_points
    FROM driver_year_points
    GROUP BY year
),
constructor_year_points AS (
    SELECT
        ra.year,
        res.constructor_id,
        SUM(res.points) AS constructor_points
    FROM results AS res
    JOIN races AS ra ON ra.race_id = res.race_id
    GROUP BY ra.year, res.constructor_id
),
max_constructor_year AS (
    SELECT
        year,
        MAX(constructor_points) AS max_constructor_points
    FROM constructor_year_points
    GROUP BY year
),
yearly_totals AS (
    SELECT
        d.year,
        d.max_driver_points,
        c.max_constructor_points,
        d.max_driver_points + c.max_constructor_points AS total_max_points
    FROM max_driver_year AS d
    JOIN max_constructor_year AS c
      ON d.year = c.year
)
SELECT
    year
FROM yearly_totals
ORDER BY total_max_points ASC, year ASC
LIMIT 3;