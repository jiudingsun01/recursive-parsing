WITH races_with_pit AS (          /* 1. only races where detailed pit–stop data exist */
    SELECT race_id
    FROM races_ext
    WHERE is_pit_data_available = 1
),
/* 2. every driver-lap in those races */
current_laps AS (
    SELECT  lp.race_id ,
            lp.lap ,
            lp.driver_id              AS driver_a ,
            lp.position               AS pos_a ,
            lp.lap_type               AS event_type
    FROM    lap_positions lp
    WHERE   lp.race_id IN (SELECT race_id FROM races_with_pit)
),
/* 3. identify the car immediately ahead of every driver on the same lap */
with_ahead AS (
    SELECT  cl.* ,
            ahead.driver_id           AS curr_ahead_driver
    FROM    current_laps      cl
    JOIN    lap_positions     ahead
           ON ahead.race_id = cl.race_id
          AND ahead.lap      = cl.lap
          AND ahead.position = cl.pos_a - 1
),
/* 4. find who (if anybody) was immediately ahead of the same driver on the
      previous lap – taking care of first laps, pit-ins/outs, retirements, etc. */
with_prev AS (
    SELECT  wa.* ,
            pa.driver_id              AS prev_ahead_driver
    FROM    with_ahead        wa
    LEFT JOIN lap_positions   ps      /* driver’s own position on previous lap */
           ON ps.race_id   = wa.race_id
          AND ps.lap       = wa.lap - 1
          AND ps.driver_id = wa.driver_a
    LEFT JOIN lap_positions   pa      /* car ahead of him on previous lap */
           ON pa.race_id   = ps.race_id
          AND pa.lap       = ps.lap
          AND pa.position  = ps.position - 1
)
/* 5. an over-take “event” happens when the car now in front was not in front
      on the previous lap (or there was no car there – e.g. start, pit exit,
      retirement of previous car, etc.).  Count such events per lap_type to
      get the number of overtakes of each “type”. */
SELECT
       COALESCE(event_type,'Unknown')          AS overtake_type ,
       COUNT(*)                                AS overtake_count
FROM   with_prev
WHERE  prev_ahead_driver IS NULL               -- new car ahead
    OR prev_ahead_driver <> curr_ahead_driver  -- different car than before
GROUP  BY event_type
ORDER  BY overtake_count DESC;