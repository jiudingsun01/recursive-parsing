WITH final_races AS (                       -- last round of each season
    SELECT 
        year,
        MAX(round) AS max_round
    FROM races
    GROUP BY year
),
driver_final AS (                            -- drivers’ totals after final race
    SELECT 
        r.year,
        ds.driver_id,
        ds.points,
        (d.forename || ' ' || d.surname) AS driver_full_name,
        ROW_NUMBER() OVER (
            PARTITION BY r.year 
            ORDER BY ds.points DESC, ds.wins DESC
        ) AS rn
    FROM driver_standings AS ds
    JOIN races             AS r  ON r.race_id = ds."race_id"
    JOIN final_races       AS fr ON fr.year = r.year AND fr.max_round = r.round
    JOIN drivers           AS d  ON d.driver_id = ds.driver_id
),
constructor_final AS (                       -- constructors’ totals after final race
    SELECT 
        r.year,
        cs.constructor_id,
        cs.points,
        c.name AS constructor_name,
        ROW_NUMBER() OVER (
            PARTITION BY r.year 
            ORDER BY cs.points DESC, cs.wins DESC
        ) AS rn
    FROM constructor_standings AS cs
    JOIN races                 AS r  ON r.race_id = cs."race_id"
    JOIN final_races           AS fr ON fr.year = r.year AND fr.max_round = r.round
    JOIN constructors          AS c  ON c.constructor_id = cs.constructor_id
)
SELECT
    df.year,
    df.driver_full_name,
    df.points        AS driver_points,
    cf.constructor_name,
    cf.points        AS constructor_points
FROM driver_final      AS df
JOIN constructor_final AS cf ON cf.year = df.year
WHERE df.rn = 1
  AND cf.rn = 1
ORDER BY df.year;