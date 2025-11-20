WITH lap_changes AS (
    /*  1.  Keep every driver’s position on the grid (lap = 0) and on
            laps 1-5 (the first five racing laps).                                        */
    SELECT
        lp."race_id",
        lp."driver_id",
        lp."lap",
        lp."position"               AS cur_pos,
        lp."lap_type",
        LAG(lp."position") OVER (
            PARTITION BY lp."race_id", lp."driver_id"
            ORDER BY lp."lap"
        )                           AS prev_pos
    FROM   "lap_positions" lp
    WHERE  lp."lap" BETWEEN 0 AND 5
), overtakes AS (
    /* 2.  Keep only those rows where the driver gained places compared
            with the previous lap and work out how many positions were gained.           */
    SELECT
        race_id,
        driver_id,
        lap,
        lap_type,
        (prev_pos - cur_pos)        AS gained          -- one “overtake” per position gained
    FROM   lap_changes
    WHERE  lap BETWEEN 1 AND 5      -- compare laps 1-5 with the preceding lap
      AND  prev_pos IS NOT NULL
      AND  prev_pos > cur_pos       -- driver moved forward (an overtake)
), categorised AS (
    /* 3.  Classify each gain. */
    SELECT
        CASE
            WHEN lap = 1                                           THEN 'start-related overtakes'
            WHEN lap_type  LIKE '%Retire%'                         THEN 'retirements'
            WHEN lap_type  LIKE '%Pit%'                            THEN 'pit stops'
            ELSE                                                        'standard on-track passes'
        END                                   AS category,
        gained
    FROM   overtakes
)
/* 4.  Sum the number of overtakes per category. */
SELECT
    category,
    SUM(gained) AS overtakes
FROM   categorised
GROUP  BY category
ORDER  BY category;