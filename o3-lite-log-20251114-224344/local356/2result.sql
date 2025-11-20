WITH race_laps AS (   -- keep only genuine race laps after the start lap
    SELECT
        race_id ,
        driver_id ,
        lap ,
        position
    FROM lap_positions
    WHERE lap_type = 'Race'        -- ignore grid / formation / pit-exit etc.
      AND lap > 1                  -- ignore first-lap (start) movements
),
laps_with_prev AS (   -- position on the previous lap
    SELECT
        rl.* ,
        LAG(position) OVER (PARTITION BY race_id , driver_id ORDER BY lap) AS prev_position
    FROM race_laps rl
),
position_changes AS ( -- translate position delta to passes made / received
    SELECT
        race_id ,
        driver_id ,
        lap ,
        CASE 
            WHEN prev_position IS NOT NULL AND prev_position > position 
                 THEN prev_position - position            -- positions gained (overtakes made)
            ELSE 0 
        END AS overtakes_made ,
        CASE 
            WHEN prev_position IS NOT NULL AND prev_position < position 
                 THEN position - prev_position            -- positions lost (overtaken)
            ELSE 0 
        END AS overtakes_received
    FROM laps_with_prev
),
filtered_changes AS ( -- discard laps influenced by own pit stops or retirements
    SELECT pc.*
    FROM position_changes pc
    LEFT JOIN pit_stops ps_now  ON ps_now.race_id = pc.race_id 
                               AND ps_now.driver_id = pc.driver_id
                               AND ps_now.lap = pc.lap              -- pit entry
    LEFT JOIN pit_stops ps_prev ON ps_prev.race_id = pc.race_id 
                                AND ps_prev.driver_id = pc.driver_id
                                AND ps_prev.lap = pc.lap - 1        -- pit exit (previous lap)
    LEFT JOIN retirements r     ON r.race_id = pc.race_id 
                                AND r.driver_id = pc.driver_id
                                AND r.lap = pc.lap                  -- retirement on this lap
    WHERE ps_now.race_id IS NULL 
      AND ps_prev.race_id IS NULL 
      AND r.race_id IS NULL
),
driver_totals AS (     -- total passes made / received per driver
    SELECT
        driver_id ,
        SUM(overtakes_made)    AS made ,
        SUM(overtakes_received) AS received
    FROM filtered_changes
    GROUP BY driver_id
)
SELECT DISTINCT de.full_name
FROM driver_totals dt
JOIN drivers_ext  de ON de.driver_id = dt.driver_id
WHERE dt.received > dt.made        -- more times overtaken than overtaking
ORDER BY de.full_name;