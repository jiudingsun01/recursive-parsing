WITH driver_year_points AS (          -- total points each driver scored in a season
    SELECT 
        r.year,
        res.driver_id,
        SUM(res.points) AS total_points
    FROM results         AS res
    JOIN races           AS r   ON r.race_id = res.race_id
    WHERE r.year >= 2001
    GROUP BY r.year, res.driver_id
    HAVING total_points > 0                 -- keep only point-scoring drivers
),
min_points_per_year AS (            -- lowest points scored by any point-scoring driver in each year
    SELECT 
        year,
        MIN(total_points) AS min_points
    FROM driver_year_points
    GROUP BY year
),
worst_drivers AS (                  -- drivers who had that minimum
    SELECT 
        dyp.year,
        dyp.driver_id
    FROM driver_year_points dyp
    JOIN min_points_per_year mp
      ON mp.year = dyp.year
     AND mp.min_points = dyp.total_points
),
worst_driver_constructors AS (      -- constructors those drivers raced for that season
    SELECT DISTINCT 
        r.year,
        res.constructor_id
    FROM worst_drivers wd
    JOIN results       AS res ON res.driver_id = wd.driver_id
    JOIN races         AS r   ON r.race_id = res.race_id
    WHERE r.year = wd.year          -- ensure same season
)
SELECT 
    c.name                                    AS constructor,
    COUNT(DISTINCT wdc.year)                  AS seasons_with_fewest_points_drivers
FROM worst_driver_constructors wdc
JOIN constructors c
  ON c.constructor_id = wdc.constructor_id
GROUP BY c.constructor_id
ORDER BY seasons_with_fewest_points_drivers DESC,
         c.name
LIMIT 5;