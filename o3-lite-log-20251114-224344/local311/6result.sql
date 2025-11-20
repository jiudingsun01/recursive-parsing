WITH last_rounds AS (
    SELECT 
        year,
        MAX(round) AS last_round
    FROM races
    GROUP BY year
),
final_races AS (
    SELECT 
        r.race_id,
        r.year
    FROM races r
    JOIN last_rounds lr
      ON r.year  = lr.year
     AND r.round = lr.last_round
),
-- constructor’s season-total points
constructor_points AS (
    SELECT 
        cs.constructor_id,
        fr.year,
        cs.points AS constructor_points
    FROM constructor_standings cs
    JOIN final_races fr
      ON cs.race_id = fr.race_id
),
-- each driver’s season-total points together with the constructor they drove for
driver_points AS (
    SELECT 
        fr.year,
        res.constructor_id,
        ds.driver_id,
        ds.points AS driver_points
    FROM driver_standings ds
    JOIN final_races fr
      ON ds.race_id = fr.race_id
    JOIN results res
      ON res.race_id = ds.race_id
     AND res.driver_id = ds.driver_id
),
-- best driver for every constructor in every year
best_driver_points AS (
    SELECT 
        year,
        constructor_id,
        MAX(driver_points) AS best_driver_points
    FROM driver_points
    GROUP BY year, constructor_id
),
-- combine constructor points with its best driver’s points
combined_points AS (
    SELECT 
        cp.year,
        cp.constructor_id,
        cp.constructor_points,
        bdp.best_driver_points,
        (cp.constructor_points + bdp.best_driver_points) AS combined_points
    FROM constructor_points cp
    JOIN best_driver_points bdp
      ON bdp.year = cp.year
     AND bdp.constructor_id = cp.constructor_id
)
SELECT 
    c.name  AS constructor_name,
    cp.year,
    ROUND(cp.combined_points, 4) AS combined_points
FROM combined_points cp
JOIN constructors c
  ON c.constructor_id = cp.constructor_id
ORDER BY cp.combined_points DESC
LIMIT 3;