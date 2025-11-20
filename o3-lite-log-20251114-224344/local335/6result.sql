WITH final_races AS (          -- final race (largest round) of every season since 2001
    SELECT r."year",
           r."race_id"
    FROM races r
    JOIN (
        SELECT "year", MAX("round") AS max_round
        FROM races
        WHERE "year" >= 2001
        GROUP BY "year"
    ) fr
      ON r."year" = fr."year" AND r."round" = fr.max_round
),

driver_points AS (             -- drivers’ total season points after the final race
    SELECT fr."year",
           ds."driver_id",
           ds."points"
    FROM final_races fr
    JOIN driver_standings ds
      ON ds."race_id" = fr."race_id"
    WHERE ds."points" > 0       -- consider only point-scoring drivers
),

min_points_per_season AS (     -- minimum points among point-scoring drivers each season
    SELECT "year",
           MIN("points") AS min_pts
    FROM driver_points
    GROUP BY "year"
),

min_point_drivers AS (         -- drivers who had the minimum points in their season
    SELECT dp."year",
           dp."driver_id"
    FROM driver_points dp
    JOIN min_points_per_season mp
      ON dp."year" = mp."year" AND dp."points" = mp.min_pts
),

driver_constructors AS (       -- constructor each min-point driver raced for in final GP
    SELECT md."year",
           r."constructor_id"
    FROM min_point_drivers md
    JOIN final_races fr
      ON md."year" = fr."year"
    JOIN results r
      ON r."race_id" = fr."race_id"
     AND r."driver_id" = md."driver_id"
)

SELECT c."name"                              AS constructor,
       COUNT(DISTINCT dc."year")             AS seasons_with_fewest_point_drivers
FROM driver_constructors dc
JOIN constructors c
  ON c."constructor_id" = dc."constructor_id"
GROUP BY c."constructor_id", c."name"
ORDER BY seasons_with_fewest_point_drivers DESC, constructor ASC
LIMIT 5;