WITH final_races AS (          -- last GP (highest round) of every season
    SELECT 
        year, 
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
final_race_ids AS (            -- race_id of each season-ending GP
    SELECT 
        r.year,
        r.race_id
    FROM races r
    JOIN final_races fr
          ON fr.year = r.year
         AND fr.max_round = r.round
),
-- drivers’ total season points (value after the last race of the year)
driver_season_points AS (
    SELECT 
        ds.driver_id,
        fr.year,
        ds.points
    FROM driver_standings AS ds
    JOIN final_race_ids AS fr
          ON fr.race_id = ds.race_id
),
-- constructors’ total season points (value after the last race of the year)
constructor_season_points AS (
    SELECT 
        cs.constructor_id,
        fr.year,
        cs.points
    FROM constructor_standings AS cs
    JOIN final_race_ids AS fr
          ON fr.race_id = cs.race_id
),
-- map drivers to the constructor they represented in each season
driver_constructor_map AS (
    SELECT 
        year,
        constructor_id,
        driver_id
    FROM team_driver_ranks          -- one row per (year, constructor, driver)
),
-- best (highest-scoring) driver for every constructor in every season
best_driver_pts AS (
    SELECT 
        dcm.constructor_id,
        dcm.year,
        MAX(dsp.points) AS best_driver_points
    FROM driver_constructor_map AS dcm
    JOIN driver_season_points AS dsp
          ON dsp.driver_id = dcm.driver_id
         AND dsp.year      = dcm.year
    GROUP BY dcm.constructor_id, dcm.year
),
-- combine constructor points with points of their best driver
combined AS (
    SELECT 
        csp.constructor_id,
        csp.year,
        csp.points                      AS constructor_points,
        bdp.best_driver_points,
        (csp.points + bdp.best_driver_points) AS combined_points
    FROM constructor_season_points AS csp
    JOIN best_driver_pts      AS bdp
          ON bdp.constructor_id = csp.constructor_id
         AND bdp.year          = csp.year
)
-- pick the three highest combined-point seasons
SELECT 
    c.name  AS constructor,
    cm.year,
    cm.combined_points
FROM combined AS cm
JOIN constructors AS c
      ON c.constructor_id = cm.constructor_id
ORDER BY cm.combined_points DESC
LIMIT 3;