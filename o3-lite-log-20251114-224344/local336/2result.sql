WITH
/* 1.  Number of cars that retired within the first five laps            */
ret_counts AS (
    SELECT 
        COUNT(*) AS retirements_overtakes
    FROM retirements
    WHERE lap IS NOT NULL 
      AND lap <= 5
),

/* 2.  Number of pit-stops carried out during the first five laps        */
pit_counts AS (
    SELECT 
        COUNT(*) AS pit_stop_overtakes
    FROM pit_stops
    WHERE lap <= 5
),

/* 3.  Position gains from the grid (lap 0) to the end of lap 1 – “start”
        related overtakes                                                */
start_moves AS (
    SELECT
        lp0.race_id,
        lp0.driver_id,
        (lp0.position - lp1.position) AS gained_positions
    FROM lap_positions AS lp0
    JOIN lap_positions AS lp1
      ON lp0.race_id  = lp1.race_id
     AND lp0.driver_id = lp1.driver_id
     AND lp0.lap = 0                      -- grid / start positions
     AND lp1.lap = 1                      -- first race lap
    WHERE lp0.position > lp1.position     -- position improved
),
start_counts AS (
    SELECT 
        COALESCE(SUM(gained_positions),0) AS start_overtakes
    FROM start_moves
),

/* 4.  Total position gains recorded from lap-to-lap in laps 1-5          */
all_moves AS (
    SELECT 
        COALESCE(SUM(lp_prev.position - lp_curr.position),0) AS total_overtakes
    FROM lap_positions AS lp_prev
    JOIN lap_positions AS lp_curr
      ON lp_prev.race_id  = lp_curr.race_id
     AND lp_prev.driver_id = lp_curr.driver_id
     AND lp_curr.lap BETWEEN 1 AND 5
     AND lp_prev.lap = lp_curr.lap - 1
    WHERE lp_prev.position > lp_curr.position
),

/* 5.  Gather every category and derive “standard” on-track passes        */
final_counts AS (
    SELECT
        rc.retirements_overtakes,
        pc.pit_stop_overtakes,
        sc.start_overtakes,
        (am.total_overtakes 
           - sc.start_overtakes 
           - rc.retirements_overtakes 
           - pc.pit_stop_overtakes)          AS standard_overtakes
    FROM ret_counts  rc
    CROSS JOIN pit_counts  pc
    CROSS JOIN start_counts sc
    CROSS JOIN all_moves   am
)

SELECT 
    retirements_overtakes,
    pit_stop_overtakes,
    start_overtakes,
    standard_overtakes
FROM final_counts;