WITH final_races AS (                    -- 1. last round of every season
    SELECT year,
           MAX(round) AS final_round
    FROM races
    GROUP BY year
),
final_race_ids AS (                      -- 2. race_id of that last round
    SELECT r.year,
           r.race_id
    FROM races r
    JOIN final_races f
      ON f.year = r.year
     AND f.final_round = r.round
),
constructor_driver_points AS (           -- 3. constructor pts + best driver pts
    SELECT
        cs.constructor_id,
        fr.year,
        cs.points                                 AS constructor_points,
        MAX(ds.points)                            AS best_driver_points
    FROM constructor_standings cs
    JOIN final_race_ids fr
      ON fr.race_id = cs.race_id                 -- only final race of season
    JOIN results res                              -- link drivers to constructors
      ON res.race_id      = cs.race_id
     AND res.constructor_id = cs.constructor_id
    JOIN driver_standings ds
      ON ds.race_id   = res.race_id
     AND ds.driver_id = res.driver_id
    GROUP BY cs.constructor_id,
             fr.year,
             cs.points
),
combined_points AS (                    -- 4. add them together
    SELECT
        constructor_id,
        year,
        constructor_points,
        best_driver_points,
        constructor_points + best_driver_points  AS combined_points
    FROM constructor_driver_points
)
SELECT
    con.name  AS constructor_name,
    cp.year,
    cp.combined_points
FROM combined_points cp
JOIN constructors con
  ON con.constructor_id = cp.constructor_id
ORDER BY cp.combined_points DESC          -- 5. top-3 overall
LIMIT 3;