WITH races_50s AS (
    SELECT
        r.driver_id,
        ra.year,
        ra.round,
        r.constructor_id
    FROM results r
    JOIN races ra ON ra."race_id" = r."race_id"
    WHERE ra.year BETWEEN 1950 AND 1959
),
season_stats AS (
    SELECT
        driver_id,
        year,
        MIN(round) AS first_round,
        MAX(round) AS last_round,
        COUNT(DISTINCT round) AS race_count
    FROM races_50s
    GROUP BY driver_id, year
),
first_last AS (
    SELECT
        s.driver_id,
        s.year,
        s.race_count,
        (SELECT constructor_id
         FROM races_50s rf
         WHERE rf.driver_id = s.driver_id
           AND rf.year     = s.year
           AND rf.round    = s.first_round
         LIMIT 1) AS first_constructor_id,
        (SELECT constructor_id
         FROM races_50s rl
         WHERE rl.driver_id = s.driver_id
           AND rl.year     = s.year
           AND rl.round    = s.last_round
         LIMIT 1) AS last_constructor_id
    FROM season_stats s
)
SELECT DISTINCT
       d.driver_id,
       d.forename || ' ' || d.surname AS driver_name
FROM first_last fl
JOIN drivers d ON d.driver_id = fl.driver_id
WHERE fl.race_count >= 2
  AND fl.first_constructor_id = fl.last_constructor_id
ORDER BY driver_name;