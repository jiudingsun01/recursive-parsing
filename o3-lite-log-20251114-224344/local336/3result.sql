WITH first_five_laps AS (      -- keep only the first-five-lap information
    SELECT
        race_id,
        driver_id,
        lap,
        position,
        lap_type
    FROM lap_positions
    WHERE lap BETWEEN 0 AND 5
)

SELECT
    CASE
        WHEN lp.lap_type LIKE 'Retirement%'          THEN 'retirements'
        WHEN lp.lap_type LIKE 'Pit Stop%'            THEN 'pit stops'
        WHEN lp.lap_type LIKE 'Starting%'            THEN 'start-related overtakes'
        ELSE                                             'standard on-track passes'
    END                                               AS category,
    COUNT(*)                                          AS overtakes
FROM   first_five_laps AS lp
WHERE  lp.lap > 0                                     -- ignore the grid (lap 0) itself
GROUP  BY category
ORDER  BY category;