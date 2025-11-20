WITH final_races AS (
    -- last (highest round) race of every season
    SELECT 
        year,
        MAX(round) AS final_round
    FROM races
    GROUP BY year
),
-- constructor points after the final race of each season
constructor_points AS (
    SELECT 
        cs.constructor_id,
        r.year,
        cs.points AS constructor_points
    FROM constructor_standings AS cs
    JOIN races            AS r  ON r.race_id = cs.race_id
    JOIN final_races      AS fr ON r.year = fr.year 
                                AND r.round = fr.final_round
),
-- map each driver to the constructor they drove for in the final race
driver_constructor_map AS (
    SELECT 
        res.race_id,
        res.driver_id,
        res.constructor_id
    FROM results AS res
    JOIN races         AS r  ON r.race_id = res.race_id
    JOIN final_races   AS fr ON r.year = fr.year 
                             AND r.round = fr.final_round
),
-- best-scoring driver (highest season total) for every constructor-season
best_driver_points AS (
    SELECT 
        dcm.constructor_id,
        r.year,
        MAX(ds.points) AS driver_points
    FROM driver_standings AS ds
    JOIN races                 AS r   ON r.race_id = ds.race_id
    JOIN final_races           AS fr  ON r.year = fr.year 
                                      AND r.round = fr.final_round
    JOIN driver_constructor_map AS dcm ON dcm.driver_id = ds.driver_id
                                       AND dcm.race_id  = ds.race_id
    GROUP BY dcm.constructor_id, r.year
),
-- combine constructor points with their best driver's points
combined AS (
    SELECT 
        bp.constructor_id,
        bp.year,
        bp.driver_points,
        cp.constructor_points,
        (bp.driver_points + cp.constructor_points) AS combined_points
    FROM best_driver_points AS bp
    JOIN constructor_points AS cp
      ON cp.constructor_id = bp.constructor_id
     AND cp.year           = bp.year
)
-- pick the top 3 constructor-season combinations by combined points
SELECT 
    c.name  AS constructor,
    combined.year,
    combined.combined_points
FROM combined
JOIN constructors AS c ON c.constructor_id = combined.constructor_id
ORDER BY combined.combined_points DESC
LIMIT 3;