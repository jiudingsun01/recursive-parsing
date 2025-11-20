WITH driver_race_constructors AS (
    SELECT 
        r.driver_id,
        ra.year,
        ra.round,
        r.constructor_id
    FROM results AS r
    JOIN races   AS ra ON ra.race_id = r."race_id"
    WHERE ra.year BETWEEN 1950 AND 1959
),
first_last AS (
    SELECT
        drc.driver_id,
        drc.year,
        MIN(drc.round)                    AS first_round,
        MAX(drc.round)                    AS last_round,
        COUNT(DISTINCT drc.round)         AS races_in_year
    FROM driver_race_constructors drc
    GROUP BY drc.driver_id, drc.year
),
first_constructor AS (
    SELECT 
        fl.driver_id,
        fl.year,
        drc.constructor_id AS first_constructor
    FROM first_last fl
    JOIN driver_race_constructors drc
         ON drc.driver_id = fl.driver_id
        AND drc.year      = fl.year
        AND drc.round     = fl.first_round
),
last_constructor AS (
    SELECT 
        fl.driver_id,
        fl.year,
        drc.constructor_id AS last_constructor
    FROM first_last fl
    JOIN driver_race_constructors drc
         ON drc.driver_id = fl.driver_id
        AND drc.year      = fl.year
        AND drc.round     = fl.last_round
)
SELECT DISTINCT
       d.forename || ' ' || d.surname AS driver_name
FROM first_last         AS fl
JOIN first_constructor  AS fc USING (driver_id, year)
JOIN last_constructor   AS lc USING (driver_id, year)
JOIN drivers            AS d  ON d.driver_id = fl.driver_id
WHERE fl.races_in_year >= 2
  AND fc.first_constructor = lc.last_constructor
ORDER BY driver_name;