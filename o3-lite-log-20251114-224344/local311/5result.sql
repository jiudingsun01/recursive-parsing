WITH
--final race (= last round) for every season
final_race_per_year AS (
    SELECT 
        year, 
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
--constructor points after the final race of the season
constructor_points AS (
    SELECT 
        cs.constructor_id,
        r.year,
        cs.points AS constructor_points
    FROM constructor_standings cs
    JOIN races r
        ON cs.race_id = r.race_id
    JOIN final_race_per_year fr
        ON r.year = fr.year 
       AND r.round = fr.max_round
),
--points each driver scored for a constructor during a season
driver_constructor_points AS (
    SELECT
        res.constructor_id,
        res.driver_id,
        r.year,
        SUM(res.points) AS driver_points
    FROM results res
    JOIN races r
        ON res.race_id = r.race_id
    GROUP BY
        res.constructor_id,
        res.driver_id,
        r.year
),
--best (highest-scoring) driver for every constructor in each season
best_driver_points AS (
    SELECT
        constructor_id,
        year,
        MAX(driver_points) AS best_driver_points
    FROM driver_constructor_points
    GROUP BY constructor_id, year
),
--combine constructor points with its best driver’s points
combined_points AS (
    SELECT
        cp.constructor_id,
        cp.year,
        cp.constructor_points,
        bdp.best_driver_points,
        (cp.constructor_points + bdp.best_driver_points) AS total_points
    FROM constructor_points cp
    JOIN best_driver_points bdp
      ON cp.constructor_id = bdp.constructor_id
     AND cp.year          = bdp.year
)
--pick the overall top-3 (constructor, year) pairs by total points
SELECT
    c.name        AS constructor,
    cb.year,
    ROUND(cb.total_points, 4) AS combined_points
FROM combined_points cb
JOIN constructors c
  ON cb.constructor_id = c.constructor_id
ORDER BY cb.total_points DESC
LIMIT 3;