WITH driver_points AS (
    SELECT ra.year,
           r.driver_id,
           SUM(r.points) AS driver_total
    FROM results r
    JOIN races ra ON ra.race_id = r.race_id
    GROUP BY ra.year, r.driver_id
),
max_driver AS (
    SELECT year,
           MAX(driver_total) AS max_driver_points
    FROM driver_points
    GROUP BY year
),
constructor_points AS (
    SELECT ra.year,
           r.constructor_id,
           SUM(r.points) AS constructor_total
    FROM results r
    JOIN races ra ON ra.race_id = r.race_id
    GROUP BY ra.year, r.constructor_id
),
max_constructor AS (
    SELECT year,
           MAX(constructor_total) AS max_constructor_points
    FROM constructor_points
    GROUP BY year
),
yearly_best_sum AS (
    SELECT md.year,
           md.max_driver_points + mc.max_constructor_points AS best_driver_constructor_sum
    FROM max_driver md
    JOIN max_constructor mc ON md.year = mc.year
)
SELECT year
FROM yearly_best_sum
ORDER BY best_driver_constructor_sum ASC, year ASC
LIMIT 3;