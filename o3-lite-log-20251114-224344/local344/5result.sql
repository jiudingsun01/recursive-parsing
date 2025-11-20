WITH races_with_pit AS (
    -- only the races that have complete pit-stop information
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
),

-- every driver’s position on every lap for those races
lap_pos AS (
    SELECT lp.race_id,
           lp.lap,
           lp.driver_id,
           lp.position
    FROM lap_positions lp
    JOIN races_with_pit rw
      ON rw.race_id = lp.race_id
),

-- the same driver’s position on the current and the previous lap
prev_curr AS (
    SELECT cur.race_id,
           cur.lap,
           cur.driver_id,
           cur.position  AS curr_pos,
           prev.position AS prev_pos
    FROM lap_pos cur
    JOIN lap_pos prev
      ON prev.race_id  = cur.race_id
     AND prev.driver_id = cur.driver_id
     AND prev.lap       = cur.lap - 1
),

-- keep only laps where the driver LOST positions
overtaken AS (
    SELECT race_id,
           lap,
           driver_id,
           curr_pos - prev_pos AS lost_places          -- number of cars now ahead
    FROM prev_curr
    WHERE curr_pos > prev_pos                         -- was ahead / level, now behind
),

-- classify the cause of each position-loss
classified AS (
    SELECT o.*,
           CASE
               WHEN o.lap = 1
                    THEN 'Race Start'                 -- grid -> first race-lap
               WHEN r.driver_id IS NOT NULL
                    THEN 'Retirement'                 -- driver retired on this lap
               WHEN ps_in.driver_id IS NOT NULL
                    THEN 'Pit-stop Entry'             -- driver entered pits this lap
               WHEN EXISTS (                          -- some other car left the pits
                        SELECT 1
                        FROM pit_stops ps_out
                        WHERE ps_out.race_id = o.race_id
                          AND ps_out.lap     = o.lap - 1
                    )
                    THEN 'Pit-stop Exit'
               ELSE 'On-track'
           END AS overtake_type
    FROM overtaken o
    LEFT JOIN pit_stops ps_in
           ON ps_in.race_id  = o.race_id
          AND ps_in.driver_id = o.driver_id
          AND ps_in.lap       = o.lap
    LEFT JOIN retirements r
           ON r.race_id  = o.race_id
          AND r.driver_id = o.driver_id
          AND r.lap       = o.lap
)

-- final count for each kind of overtake
SELECT   overtake_type,
         SUM(lost_places) AS total_overtakes
FROM     classified
GROUP BY overtake_type
ORDER BY total_overtakes DESC;