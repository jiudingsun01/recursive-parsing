WITH lap_pos AS (
    /* keep positions for grid (lap 0) and the first five race laps */
    SELECT
        race_id,
        driver_id,
        lap,
        position
    FROM lap_positions
    WHERE lap BETWEEN 0 AND 5
),
lap_changes AS (
    /* difference in position for every driver from one lap to the next   */
    SELECT
        c.race_id,
        c.lap,                     -- current lap (1 … 5)
        c.driver_id,
        p.position  AS prev_pos,   -- position previous lap
        c.position  AS curr_pos,   -- position this lap
        CASE 
            WHEN p.position > c.position    -- driver moved up the order
            THEN p.position - c.position    -- positions gained (= overtakes)
            ELSE 0
        END        AS gained
    FROM lap_pos  AS c
    JOIN lap_pos  AS p
      ON  c.race_id  = p.race_id
      AND c.driver_id = p.driver_id
      AND c.lap       = p.lap + 1
    WHERE c.lap BETWEEN 1 AND 5               -- only laps 1-5
),
totals AS (
    SELECT
        COALESCE(SUM(gained),0)                                                    AS total_overtakes,
        COALESCE(SUM(CASE WHEN lap = 1 THEN gained ELSE 0 END),0)                  AS start_related
    FROM   lap_changes
),
ret AS (
    SELECT COALESCE(COUNT(*),0) AS retirement_passes
    FROM   retirements
    WHERE  lap IS NOT NULL AND lap <= 5
),
pst AS (
    SELECT COALESCE(COUNT(*),0) AS pit_passes
    FROM   pit_stops
    WHERE  lap IS NOT NULL AND lap <= 5
)
SELECT
    ret.retirement_passes                       AS retirements,
    pst.pit_passes                              AS pit_stops,
    totals.start_related                        AS start_related_overtakes,
    CASE
        WHEN totals.total_overtakes 
               - totals.start_related 
               - ret.retirement_passes 
               - pst.pit_passes < 0
        THEN 0
        ELSE totals.total_overtakes 
               - totals.start_related 
               - ret.retirement_passes 
               - pst.pit_passes
    END                                         AS standard_on_track_passes
FROM   totals
CROSS  JOIN ret
CROSS  JOIN pst;