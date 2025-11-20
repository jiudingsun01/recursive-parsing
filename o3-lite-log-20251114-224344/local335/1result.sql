WITH driver_year_points AS (          -- total points per driver in a season
    SELECT 
        ra.year,
        re.driver_id,
        SUM(re.points) AS total_points
    FROM results AS re
    JOIN races   AS ra ON ra.race_id = re."race_id"
    WHERE ra.year >= 2001
    GROUP BY ra.year, re.driver_id
),
point_scorers AS (                    -- keep only drivers who scored > 0 pts
    SELECT *
    FROM driver_year_points
    WHERE total_points > 0
),
min_points_per_year AS (              -- lowest points among point-scorers each year
    SELECT 
        year,
        MIN(total_points) AS min_points
    FROM point_scorers
    GROUP BY year
),
least_scoring_drivers AS (            -- drivers who had that minimum
    SELECT 
        p.year,
        p.driver_id
    FROM point_scorers p
    JOIN min_points_per_year m
      ON p.year = m.year 
     AND p.total_points = m.min_points
),
driver_year_constructors AS (         -- constructors each such driver raced for that year
    SELECT DISTINCT
        ra.year,
        re.constructor_id,
        re.driver_id
    FROM results  AS re
    JOIN races    AS ra ON ra.race_id = re."race_id"
    WHERE ra.year >= 2001
),
constructor_least_year AS (           -- constructors that had at least one min-point driver
    SELECT DISTINCT
        d.year,
        c.constructor_id
    FROM least_scoring_drivers d
    JOIN driver_year_constructors c
      ON c.year = d.year
     AND c.driver_id = d.driver_id
)
SELECT 
    co.name                           AS constructor,
    COUNT(*)                          AS seasons_with_least_scoring_driver
FROM constructor_least_year cl
JOIN constructors co
  ON co.constructor_id = cl.constructor_id
GROUP BY cl.constructor_id
ORDER BY seasons_with_least_scoring_driver DESC, constructor
LIMIT 5;