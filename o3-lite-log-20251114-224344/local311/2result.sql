WITH final_races AS (                         -- last GP of every season
    SELECT year,
           MAX(round) AS max_round
    FROM races
    GROUP BY year
),
final_race_ids AS (                           -- race_id of that last GP
    SELECT r.year,
           r.race_id
    FROM races r
    JOIN final_races fr
      ON fr.year = r.year
     AND fr.max_round = r.round
),
team_points AS (                              -- constructor’s season points
    SELECT cs.constructor_id,
           fr.year,
           cs.points AS team_points
    FROM constructor_standings cs
    JOIN final_race_ids fr
      ON fr.race_id = cs.race_id
),
best_driver_points AS (                       -- best driver of that constructor
    SELECT d.constructor_id,
           fr.year,
           MAX(ds.points) AS driver_points
    FROM driver_standings ds
    JOIN final_race_ids fr
      ON fr.race_id = ds.race_id
    JOIN drives d                              -- links driver to constructor for the season
      ON d.driver_id = ds.driver_id
     AND d.year      = fr.year
    GROUP BY d.constructor_id,
             fr.year
),
combined AS (                                 -- add together team + best-driver points
    SELECT tp.constructor_id,
           tp.year,
           tp.team_points,
           COALESCE(bdp.driver_points,0) AS best_driver_points,
           tp.team_points + COALESCE(bdp.driver_points,0) AS combined_points
    FROM team_points tp
    LEFT JOIN best_driver_points bdp
      ON bdp.constructor_id = tp.constructor_id
     AND bdp.year          = tp.year
),
ranked AS (                                   -- rank by combined points
    SELECT c.name AS constructor_name,
           comb.year,
           comb.combined_points,
           DENSE_RANK() OVER (ORDER BY comb.combined_points DESC) AS rnk
    FROM combined comb
    JOIN constructors c
      ON c.constructor_id = comb.constructor_id
)
SELECT constructor_name,
       year,
       combined_points
FROM ranked
WHERE rnk <= 3                                -- top-3 all-time
ORDER BY combined_points DESC,
         constructor_name,
         year;