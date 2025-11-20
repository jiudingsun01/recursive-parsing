WITH driver_year_stats AS (
    /* 1.  Driver-season summary for the 1950s            */
    SELECT
        r.driver_id,
        ra.year,
        MIN(ra.round) AS first_round,
        MAX(ra.round) AS last_round,
        COUNT(DISTINCT ra.round) AS race_cnt
    FROM results        r
    JOIN races          ra ON ra.race_id = r.race_id
    WHERE ra.year BETWEEN 1950 AND 1959
    GROUP BY r.driver_id, ra.year
    HAVING race_cnt >= 2                       -- took part in ≥ 2 distinct rounds
),
first_constructor AS (
    /* 2.  Constructor used in the driver’s first race of the season */
    SELECT
        d.driver_id,
        d.year,
        r.constructor_id AS first_constructor
    FROM driver_year_stats d
    JOIN races   ra ON ra.year  = d.year  AND ra.round = d.first_round
    JOIN results r  ON r.race_id = ra.race_id AND r.driver_id = d.driver_id
),
last_constructor AS (
    /* 3.  Constructor used in the driver’s last race of the season  */
    SELECT
        d.driver_id,
        d.year,
        r.constructor_id AS last_constructor
    FROM driver_year_stats d
    JOIN races   ra ON ra.year  = d.year  AND ra.round = d.last_round
    JOIN results r  ON r.race_id = ra.race_id AND r.driver_id = d.driver_id
),
qualified_seasons AS (
    /* 4.  Seasons where first and last constructors match           */
    SELECT
        f.driver_id,
        f.year
    FROM first_constructor f
    JOIN last_constructor  l
      ON l.driver_id = f.driver_id
     AND l.year      = f.year
    WHERE f.first_constructor = l.last_constructor
)
SELECT DISTINCT
       d.driver_id,
       d.forename || ' ' || d.surname AS driver_name
FROM   qualified_seasons qs
JOIN   drivers           d ON d.driver_id = qs.driver_id
ORDER  BY driver_name;