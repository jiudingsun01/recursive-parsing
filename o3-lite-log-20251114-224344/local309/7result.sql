WITH final_races AS (                         -- last GP (highest round) of every season
    SELECT 
        year,
        MAX(round) AS final_round
    FROM races
    GROUP BY year
),
last_race_ids AS (                            -- race_id of every season-ending GP
    SELECT 
        r.year,
        r.race_id
    FROM races r
    JOIN final_races f
      ON r.year  = f.year
     AND r.round = f.final_round
),
champion_drivers AS (                         -- driver(s) leading after final round
    SELECT 
        lr.year,
        COALESCE(d.full_name, d.forename || ' ' || d.surname) AS driver_name
    FROM last_race_ids      lr
    JOIN driver_standings   ds ON ds.race_id = lr.race_id
    JOIN drivers            d  ON d.driver_id = ds.driver_id
    WHERE ds.position = 1                    -- P1 in final standings
),
champion_constructors AS (                    -- constructor(s) leading after final round
    SELECT 
        lr.year,
        c.name AS constructor_name
    FROM last_race_ids         lr
    JOIN constructor_standings cs ON cs.race_id = lr.race_id
    JOIN constructors          c  ON c.constructor_id = cs.constructor_id
    WHERE cs.position = 1                     -- P1 in final standings
)
SELECT 
    cd.year,
    cd.driver_name,
    cc.constructor_name
FROM champion_drivers cd
JOIN champion_constructors cc USING (year)
ORDER BY cd.year;