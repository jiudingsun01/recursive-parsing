WITH driver_year_stats AS (
    -- 1.  Driver participation per season (1950-1959)
    SELECT
        res.driver_id,
        ra.year,
        MIN(ra.round)  AS first_round,
        MAX(ra.round)  AS last_round,
        COUNT(DISTINCT ra.round) AS rounds_entered
    FROM results  res
    JOIN races    ra  ON ra.race_id = res.race_id
    WHERE ra.year BETWEEN 1950 AND 1959
    GROUP BY res.driver_id, ra.year
    HAVING rounds_entered >= 2          -- must have driven at least two different rounds
),
first_last_constructors AS (
    -- 2.  Constructor in driver’s first and last race of that season
    SELECT
        dys.driver_id,
        dys.year,
        MIN(CASE WHEN ra.round = dys.first_round THEN res.constructor_id END) AS first_constructor_id,
        MIN(CASE WHEN ra.round = dys.last_round  THEN res.constructor_id END) AS last_constructor_id
    FROM driver_year_stats dys
    JOIN results  res ON res.driver_id = dys.driver_id
    JOIN races    ra  ON ra.race_id    = res.race_id
                     AND ra.year       = dys.year          -- keep within the same season
    GROUP BY dys.driver_id, dys.year
)
-- 3.  Drivers whose first and last constructors of a season are identical
SELECT DISTINCT
       dr.forename || ' ' || dr.surname AS driver_name
FROM   first_last_constructors flc
JOIN   drivers dr ON dr.driver_id = flc.driver_id
WHERE  flc.first_constructor_id = flc.last_constructor_id
ORDER  BY driver_name;