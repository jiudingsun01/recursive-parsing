WITH races_with_pit_data AS (
    /* 1.  Only keep races that have pit-stop information                       */
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
), driver_laps AS (
    /* 2. Lap-by-lap positions for those races                                  */
    SELECT  lp.race_id,
            lp.driver_id,
            lp.lap,
            lp.position,
            lp.lap_type
    FROM lap_positions AS lp
    JOIN races_with_pit_data USING (race_id)
), laps_with_prev AS (
    /* 3.  Add previous-lap position for every driver                           */
    SELECT  race_id,
            driver_id,
            lap,
            position,
            lap_type,
            LAG(position) OVER (PARTITION BY race_id, driver_id
                                ORDER BY lap)     AS prev_position
    FROM    driver_laps
), gained_positions AS (
    /* 4.  Keep only laps where the driver moved forward (i.e. made passes)     */
    SELECT  *,
            (prev_position - position) AS positions_gained
    FROM    laps_with_prev
    WHERE   prev_position IS NOT NULL
      AND   prev_position > position                -- driver is now ahead
), overtakes AS (
    /* 5.  Classify each pass by the kind of lap on which it happened           */
    SELECT
        CASE
            WHEN lap_type LIKE 'Pit Stop Entry%' THEN 'Pit-stop entry'
            WHEN lap_type LIKE 'Pit Stop Exit%'  THEN 'Pit-stop exit'
            WHEN lap_type LIKE 'Retirement%'     THEN 'Retirement'
            WHEN lap_type LIKE 'Starting Position%' THEN 'Race start'
            ELSE 'On-track'
        END                                            AS overtake_type,
        positions_gained                               AS overtakes
    FROM    gained_positions
)
SELECT  overtake_type,
        SUM(overtakes) AS total_overtakes
FROM    overtakes
GROUP BY overtake_type
ORDER BY total_overtakes DESC;