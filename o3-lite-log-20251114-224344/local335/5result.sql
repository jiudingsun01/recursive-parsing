WITH yearly_driver_points AS (
    -- points each driver scored for every constructor in a season (since 2001)
    SELECT 
        ra.year,
        r.driver_id,
        r.constructor_id,
        SUM(r.points) AS constructor_points
    FROM results r
    JOIN races ra ON ra.race_id = r."race_id"
    WHERE ra.year >= 2001
    GROUP BY ra.year, r.driver_id, r.constructor_id
),
driver_primary_constructor AS (
    -- choose the constructor with which the driver scored most of his points that season
    SELECT year,
           driver_id,
           constructor_id
    FROM (
        SELECT 
            year,
            driver_id,
            constructor_id,
            constructor_points,
            ROW_NUMBER() OVER (
                PARTITION BY year, driver_id
                ORDER BY constructor_points DESC, constructor_id
            ) AS rn
        FROM yearly_driver_points
    )
    WHERE rn = 1
),
driver_season_points AS (
    -- total points per driver in a season
    SELECT 
        year,
        driver_id,
        SUM(constructor_points) AS total_points
    FROM yearly_driver_points
    GROUP BY year, driver_id
    HAVING total_points > 0            -- only point-scoring drivers
),
drivers_with_constructor AS (
    -- attach primary constructor to every point-scoring driver/season
    SELECT 
        d.year,
        d.driver_id,
        d.total_points,
        pc.constructor_id
    FROM driver_season_points d
    JOIN driver_primary_constructor pc
      ON d.year = pc.year 
     AND d.driver_id = pc.driver_id
),
min_points_per_season AS (
    -- minimum positive points scored by any driver in each season
    SELECT 
        year,
        MIN(total_points) AS min_pts
    FROM drivers_with_constructor
    GROUP BY year
),
worst_driver_constructors AS (
    -- constructors whose driver(s) had that season-minimum
    SELECT 
        dwc.year,
        dwc.constructor_id
    FROM drivers_with_constructor dwc
    JOIN min_points_per_season m
      ON dwc.year = m.year 
     AND dwc.total_points = m.min_pts
),
constructor_season_counts AS (
    -- how many seasons each constructor appears in this role
    SELECT 
        constructor_id,
        COUNT(DISTINCT year) AS seasons_with_fewest_pts_driver
    FROM worst_driver_constructors
    GROUP BY constructor_id
)
SELECT 
    c.name AS constructor,
    cs.seasons_with_fewest_pts_driver AS seasons_count
FROM constructor_season_counts cs
JOIN constructors c ON c.constructor_id = cs.constructor_id
ORDER BY seasons_count DESC, constructor
LIMIT 5;