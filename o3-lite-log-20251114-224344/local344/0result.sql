/*  Count each kind of over-take that occurs between two consecutive laps,
    restricted to races where detailed pit–stop information is available.     */

WITH races_with_pit AS (
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
),

/*  For every driver on every lap find the car directly in front of him       */
lap_with_ahead AS (
    SELECT
        lp.race_id,
        lp.lap,
        lp.driver_id,
        lp.position,
        lp.lap_type,
        LAG(lp.driver_id) OVER (PARTITION BY lp.race_id, lp.lap
                                ORDER BY lp.position)      AS ahead_driver_id
    FROM lap_positions lp
    JOIN races_with_pit rwp
      ON rwp.race_id = lp.race_id
),

/*  Add information from the previous lap (for the same driver)               */
lap_with_prev AS (
    SELECT
        l.*,
        LAG(ahead_driver_id) OVER (PARTITION BY race_id, driver_id
                                   ORDER BY lap)           AS prev_ahead_driver_id,
        LAG(lap_type)        OVER (PARTITION BY race_id, driver_id
                                   ORDER BY lap)           AS prev_lap_type
    FROM lap_with_ahead l
),

/*  An over-take is recorded when the car directly in front changes           */
possible_overtakes AS (
    SELECT *
    FROM   lap_with_prev
    WHERE  ahead_driver_id IS NOT NULL
      AND (prev_ahead_driver_id IS NULL
           OR prev_ahead_driver_id <> ahead_driver_id)
),

/*  Classify each change                                                       */
classified AS (
    SELECT
        po.*,
        CASE
            /* Grid to first-lap changes */
            WHEN prev_lap_type LIKE 'Starting Position%'               THEN 'Race Start'

            /* Car in front retires on this lap */
            WHEN EXISTS ( SELECT 1
                          FROM retirements r
                          WHERE r.race_id  = po.race_id
                            AND r.driver_id = po.prev_ahead_driver_id
                            AND r.lap       = po.lap )                 THEN 'Retirement'

            /* Losing driver performs a pit-stop on this lap */
            WHEN EXISTS ( SELECT 1
                          FROM pit_stops ps
                          WHERE ps.race_id  = po.race_id
                            AND ps.driver_id = po.driver_id
                            AND ps.lap       = po.lap )                THEN 'Pit Stop'

            /* Everything else happened on track                           */
            ELSE 'On Track'
        END AS overtake_type
    FROM possible_overtakes po
)

/*  Final count for every over-take category                                  */
SELECT
    overtake_type,
    COUNT(*) AS overtake_count
FROM   classified
GROUP  BY overtake_type
ORDER  BY overtake_count DESC;