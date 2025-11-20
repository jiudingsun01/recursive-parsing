WITH driver_races AS (
    -- every race a driver started in the 1950-1959 decade
    SELECT
        res.driver_id,
        res.constructor_id,
        r.year,
        r.round
    FROM results AS res
    JOIN races   AS r ON r.race_id = res.race_id
    WHERE r.year BETWEEN 1950 AND 1959
),
driver_season_stats AS (
    -- first/last round of that season and how many different rounds the driver raced
    SELECT
        driver_id,
        year,
        MIN(round) AS first_round,
        MAX(round) AS last_round,
        COUNT(DISTINCT round) AS rounds_taken_part
    FROM driver_races
    GROUP BY driver_id, year
),
first_race_constructors AS (
    -- constructor used in the driver’s first race of the season
    SELECT
        dr.driver_id,
        dr.year,
        dr.constructor_id
    FROM driver_races AS dr
    JOIN driver_season_stats AS dss
      ON dss.driver_id = dr.driver_id
     AND dss.year      = dr.year
     AND dr.round      = dss.first_round
),
last_race_constructors AS (
    -- constructor used in the driver’s last race of the season
    SELECT
        dr.driver_id,
        dr.year,
        dr.constructor_id
    FROM driver_races AS dr
    JOIN driver_season_stats AS dss
      ON dss.driver_id = dr.driver_id
     AND dss.year      = dr.year
     AND dr.round      = dss.last_round
),
qualified_seasons AS (
    -- seasons where first and last constructor are identical and ≥2 rounds were raced
    SELECT DISTINCT
        dss.driver_id
    FROM driver_season_stats   AS dss
    JOIN first_race_constructors AS f ON f.driver_id = dss.driver_id AND f.year = dss.year
    JOIN last_race_constructors  AS l ON l.driver_id = dss.driver_id AND l.year = dss.year
    WHERE dss.rounds_taken_part >= 2
      AND f.constructor_id = l.constructor_id
)
SELECT DISTINCT
       d.forename || ' ' || d.surname AS driver_name
FROM   qualified_seasons AS qs
JOIN   drivers            AS d ON d.driver_id = qs.driver_id
ORDER  BY driver_name;