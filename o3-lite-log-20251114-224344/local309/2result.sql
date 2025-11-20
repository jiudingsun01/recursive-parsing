WITH last_round_per_year AS (
    SELECT 
        year,
        MAX(round) AS last_round
    FROM races
    GROUP BY year
),
driver_champions AS (
    SELECT 
        r.year,
        d.driver_id,
        d.forename || ' ' || d.surname AS driver_full_name,
        ds.points AS driver_points
    FROM driver_standings ds
    JOIN races r              ON r."race_id" = ds."race_id"
    JOIN last_round_per_year lr
         ON lr.year = r.year AND lr.last_round = r.round
    JOIN drivers d            ON d."driver_id" = ds."driver_id"
    WHERE ds.points = (
        SELECT MAX(ds2.points)
        FROM driver_standings ds2
        JOIN races r2 ON r2."race_id" = ds2."race_id"
        WHERE r2.year = r.year
          AND r2.round = lr.last_round
    )
),
constructor_champions AS (
    SELECT 
        r.year,
        c.constructor_id,
        c.name AS constructor_name,
        cs.points AS constructor_points
    FROM constructor_standings cs
    JOIN races r              ON r."race_id" = cs."race_id"
    JOIN last_round_per_year lr
         ON lr.year = r.year AND lr.last_round = r.round
    JOIN constructors c       ON c."constructor_id" = cs."constructor_id"
    WHERE cs.points = (
        SELECT MAX(cs2.points)
        FROM constructor_standings cs2
        JOIN races r2 ON r2."race_id" = cs2."race_id"
        WHERE r2.year = r.year
          AND r2.round = lr.last_round
    )
)
SELECT 
    dc.year,
    dc.driver_full_name  AS champion_driver,
    dc.driver_points,
    cc.constructor_name  AS champion_constructor,
    cc.constructor_points
FROM driver_champions dc
JOIN constructor_champions cc
  ON dc.year = cc.year
ORDER BY dc.year;