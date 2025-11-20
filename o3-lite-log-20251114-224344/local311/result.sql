WITH final_races AS (
    SELECT
        year,
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
final_race_ids AS (
    SELECT
        r.race_id,
        r.year
    FROM races r
    JOIN final_races fr
      ON r.year = fr.year
     AND r.round = fr.max_round
),
team_points AS (
    /* Constructor (team) points in the last race of each season          */
    SELECT
        cs.constructor_id,
        fri.year,
        cs.points AS team_points
    FROM constructor_standings cs
    JOIN final_race_ids fri
      ON cs.race_id = fri.race_id
),
driver_points AS (
    /* Driver season-total points, tied to the constructor they drove for */
    SELECT
        res.constructor_id,
        fri.year,
        ds.driver_id,
        ds.points AS driver_points
    FROM driver_standings ds
    JOIN final_race_ids fri
      ON ds.race_id = fri.race_id
    JOIN results res                       -- to know which constructor the driver is with
      ON res.race_id  = ds.race_id
     AND res.driver_id = ds.driver_id
),
best_driver_per_constructor AS (
    /* Best (highest-scoring) driver for each constructor & season */
    SELECT
        constructor_id,
        year,
        MAX(driver_points) AS best_driver_points
    FROM driver_points
    GROUP BY constructor_id, year
),
combined_points AS (
    /* Add team points and best driver points */
    SELECT
        tp.constructor_id,
        tp.year,
        tp.team_points,
        bd.best_driver_points,
        tp.team_points + bd.best_driver_points AS combined_points
    FROM team_points tp
    JOIN best_driver_per_constructor bd
      ON tp.constructor_id = bd.constructor_id
     AND tp.year          = bd.year
),
top_three AS (
    SELECT
        c.name  AS constructor_name,
        cp.year,
        cp.combined_points
    FROM combined_points cp
    JOIN constructors c
      ON c.constructor_id = cp.constructor_id
    ORDER BY cp.combined_points DESC
    LIMIT 3
)
SELECT
    constructor_name,
    year,
    combined_points
FROM top_three;