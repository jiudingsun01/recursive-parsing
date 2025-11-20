WITH driver_points AS (
    /* 1.  Total points scored by every driver in each season (since 2001)   */
    SELECT 
        r.year,
        res.driver_id,
        SUM(res.points) AS total_points
    FROM results AS res
    JOIN races   AS r ON r.race_id = res."race_id"
    WHERE r.year >= 2001
    GROUP BY r.year, res.driver_id
    HAVING total_points > 0                 -- consider only point-scoring drivers
),
driver_min_points AS (
    /* 2.  Minimum points scored (among point-scorers) in every season       */
    SELECT 
        year,
        MIN(total_points) AS min_points
    FROM driver_points
    GROUP BY year
),
bottom_drivers AS (
    /* 3.  Drivers who ended a season with that minimum points tally         */
    SELECT 
        dp.year,
        dp.driver_id
    FROM driver_points AS dp
    JOIN driver_min_points AS mp
      ON dp.year = mp.year 
     AND dp.total_points = mp.min_points
),
driver_constructor AS (
    /* 4.  All constructors each “bottom-points” driver raced for that year  */
    SELECT DISTINCT 
        r.year,
        res.constructor_id
    FROM bottom_drivers AS bd
    JOIN results      AS res ON res.driver_id = bd.driver_id
    JOIN races        AS r   ON r.race_id = res.race_id
                             AND r.year     = bd.year          -- same season
),
constructor_counts AS (
    /* 5.  Count how many seasons each constructor had a lowest-scoring driver */
    SELECT 
        constructor_id,
        COUNT(DISTINCT year) AS seasons_with_fewest_point_drivers
    FROM driver_constructor
    GROUP BY constructor_id
)
/* 6.  Return the five constructors with the most such seasons              */
SELECT 
    c.name AS constructor,
    cc.seasons_with_fewest_point_drivers
FROM constructor_counts AS cc
JOIN constructors AS c ON c.constructor_id = cc.constructor_id
ORDER BY 
    cc.seasons_with_fewest_point_drivers DESC,
    c.name
LIMIT 5;