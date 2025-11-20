WITH final_races AS (
    /* final race (last round) of each season */
    SELECT
        year,
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
race_year AS (
    /* get the race_id of that last round for each season */
    SELECT
        r.year,
        r.race_id
    FROM races r
    JOIN final_races fr
        ON fr.year = r.year
       AND fr.max_round = r.round
),
driver_points AS (
    /* drivers’ final-season points together with the constructor
       they drove for in the last race of the year                */
    SELECT
        ry.year,
        res.constructor_id,
        ds.driver_id,
        ds.points       AS driver_points
    FROM driver_standings  ds
    JOIN race_year   ry  ON ry.race_id = ds.race_id
    JOIN results     res ON res.race_id = ds.race_id
                         AND res.driver_id = ds.driver_id
),
best_driver_points AS (
    /* best (highest-scoring) driver per constructor per year */
    SELECT
        year,
        constructor_id,
        MAX(driver_points) AS best_driver_points
    FROM driver_points
    GROUP BY year, constructor_id
),
team_points AS (
    /* constructor (team) points in final standings each year */
    SELECT
        ry.year,
        cs.constructor_id,
        cs.points AS team_points
    FROM constructor_standings cs
    JOIN race_year ry
      ON ry.race_id = cs.race_id
),
combined AS (
    /* add best driver points to team points */
    SELECT
        b.year,
        b.constructor_id,
        b.best_driver_points,
        t.team_points,
        (b.best_driver_points + t.team_points) AS combined_points
    FROM best_driver_points b
    JOIN team_points t
      ON t.year = b.year
     AND t.constructor_id = b.constructor_id
)
SELECT
    con.name  AS constructor,
    combined.year,
    combined.combined_points
FROM combined
JOIN constructors con ON con.constructor_id = combined.constructor_id
ORDER BY combined.combined_points DESC
LIMIT 3;