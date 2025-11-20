WITH race_years AS (               -- all races from 2001 onward
    SELECT race_id,
           year
    FROM races
    WHERE year >= 2001
),
driver_year_points AS (            -- season-total points for every driver
    SELECT ry.year,
           r.driver_id,
           SUM(r.points) AS total_points
    FROM results r
    JOIN race_years ry ON ry.race_id = r.race_id
    GROUP BY ry.year, r.driver_id
),
point_scorers AS (                 -- keep only drivers who scored > 0
    SELECT *
    FROM driver_year_points
    WHERE total_points > 0
),
min_points_per_year AS (           -- lowest points scored by any point-scoring driver each year
    SELECT year,
           MIN(total_points) AS min_points
    FROM point_scorers
    GROUP BY year
),
min_point_drivers AS (             -- drivers who had that lowest total
    SELECT ps.year,
           ps.driver_id,
           ps.total_points
    FROM point_scorers ps
    JOIN min_points_per_year mp
      ON mp.year = ps.year
     AND mp.min_points = ps.total_points
),
driver_year_constructor_points AS ( -- how many points each driver scored for each constructor that season
    SELECT ry.year,
           r.driver_id,
           r.constructor_id,
           SUM(r.points) AS constructor_points
    FROM results r
    JOIN race_years ry ON ry.race_id = r.race_id
    GROUP BY ry.year, r.driver_id, r.constructor_id
),
driver_main_constructor AS (        -- for each driver-season pick the constructor they scored most points with
    SELECT year,
           driver_id,
           constructor_id
    FROM (
        SELECT year,
               driver_id,
               constructor_id,
               constructor_points,
               RANK() OVER (PARTITION BY year, driver_id ORDER BY constructor_points DESC) AS rk
        FROM driver_year_constructor_points
    )
    WHERE rk = 1
),
min_driver_constructors AS (        -- constructors of the minimum-point drivers each season
    SELECT mp.year,
           dmc.constructor_id
    FROM min_point_drivers mp
    JOIN driver_main_constructor dmc
      ON dmc.year = mp.year
     AND dmc.driver_id = mp.driver_id
),
constructor_season_counts AS (      -- count seasons per constructor
    SELECT constructor_id,
           COUNT(DISTINCT year) AS seasons_with_fewest_pts
    FROM min_driver_constructors
    GROUP BY constructor_id
)
SELECT c.name,
       csc.seasons_with_fewest_pts
FROM constructor_season_counts csc
JOIN constructors c ON c.constructor_id = csc.constructor_id
ORDER BY csc.seasons_with_fewest_pts DESC,
         c.name
LIMIT 5;