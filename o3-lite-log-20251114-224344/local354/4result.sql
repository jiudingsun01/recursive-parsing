WITH first_last AS (
    /* get the constructor of the first and last race for every driver-season in the 1950s */
    SELECT 
        year,
        driver_id,
        MAX(CASE WHEN is_first_drive_of_season = 1 THEN constructor_id END) AS first_constructor_id,
        MAX(CASE WHEN is_final_drive_of_season = 1 THEN constructor_id END) AS last_constructor_id
    FROM drives
    WHERE year BETWEEN 1950 AND 1959
    GROUP BY year, driver_id
),
driver_rounds AS (
    /* how many different rounds did each driver start in that season?   */
    SELECT 
        r.driver_id,
        ra.year,
        COUNT(DISTINCT ra.round) AS rounds_cnt
    FROM results        r
    JOIN races          ra ON ra.race_id = r.race_id
    WHERE ra.year BETWEEN 1950 AND 1959
    GROUP BY ra.year, r.driver_id
),
qualified AS (
    /* keep the seasons where first and last constructor are the same
       and the driver started at least two rounds               */
    SELECT 
        fl.year,
        fl.driver_id
    FROM first_last fl
    JOIN driver_rounds dr
          ON dr.year = fl.year
         AND dr.driver_id = fl.driver_id
    WHERE fl.first_constructor_id = fl.last_constructor_id
      AND dr.rounds_cnt >= 2
)
SELECT DISTINCT 
       d.forename || ' ' || d.surname AS driver_name
FROM qualified q
JOIN drivers  d ON d.driver_id = q.driver_id
ORDER BY driver_name;