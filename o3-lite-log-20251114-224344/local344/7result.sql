WITH races_with_pit AS (      -- 1. only races that have pit-stop information
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
),
driver_laps AS (              -- 2. every driver’s position per lap + previous-lap position
    SELECT
        lp.race_id,
        lp.driver_id,
        lp.lap,
        lp.position,
        lp.lap_type,
        LAG(lp.position) OVER (PARTITION BY lp.race_id, lp.driver_id
                               ORDER BY lp.lap) AS prev_pos
    FROM lap_positions AS lp
    JOIN races_with_pit  USING (race_id)
),
position_changes AS (         -- 3. keep laps where the driver LOST places (= was overtaken)
    SELECT
        COALESCE(lap_type, 'Unknown')      AS overtake_type,
        (position - prev_pos)              AS places_lost          -- number of cars that passed
    FROM driver_laps
    WHERE prev_pos IS NOT NULL
      AND position  > prev_pos             -- driver was ahead, now behind
)
-- 4. total number of overtakes by type
SELECT
    overtake_type,
    SUM(places_lost) AS total_overtakes
FROM position_changes
GROUP BY overtake_type
ORDER BY total_overtakes DESC;