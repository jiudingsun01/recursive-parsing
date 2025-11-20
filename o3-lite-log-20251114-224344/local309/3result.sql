WITH final_round_per_year AS (
    SELECT 
        year,
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
final_races AS (
    SELECT 
        r.year,
        r.race_id
    FROM races r
    JOIN final_round_per_year f
      ON r.year  = f.year
     AND r.round = f.max_round
),
driver_champions AS (
    /* driver standing winner (position = 1) in final race of season */
    SELECT 
        fr.year,
        ds.driver_id
    FROM final_races fr
    JOIN driver_standings ds
      ON ds.race_id = fr.race_id
    WHERE ds.position = 1
),
constructor_champions AS (
    /* constructor standing winner (position = 1) in final race of season */
    SELECT 
        fr.year,
        cs.constructor_id
    FROM final_races fr
    JOIN constructor_standings cs
      ON cs.race_id = fr.race_id
    WHERE cs.position = 1
)
SELECT 
    dc.year,
    de.full_name   AS driver_full_name,
    c.name         AS constructor_name
FROM driver_champions dc
JOIN drivers_ext          de ON de.driver_id      = dc.driver_id
JOIN constructor_champions cc ON cc.year          = dc.year
JOIN constructors          c  ON c.constructor_id = cc.constructor_id
ORDER BY dc.year;