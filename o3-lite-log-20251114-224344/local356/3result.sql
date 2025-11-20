WITH
/* laps that coincide with a pit-stop by **any** driver in that race            */
pit_laps AS (
    SELECT DISTINCT race_id , lap
    FROM pit_stops
),
/* laps in which **any** driver retired                                         */
retire_laps AS (
    SELECT DISTINCT race_id , lap
    FROM retirements
),
/* every driver’s consecutive race-lap positions (lap 0 is the grid – ignore)  */
driver_laps AS (
    SELECT
        lp.race_id,
        lp.driver_id,
        lp.lap,
        lp.position,
        LAG(lp.position) OVER (PARTITION BY lp.race_id, lp.driver_id
                               ORDER BY lp.lap)              AS prev_position,
        LAG(lp.lap)      OVER (PARTITION BY lp.race_id, lp.driver_id
                               ORDER BY lp.lap)              AS prev_lap
    FROM lap_positions AS lp
    WHERE lp.lap_type = 'Race'          -- keep only normal race-laps
),
/* keep only genuine on-track lap-to-lap changes                                 */
clean_changes AS (
    SELECT
        race_id,
        driver_id,
        (prev_position - position) AS delta                 -- +ve = overtake, –ve = lost
    FROM driver_laps dl
    WHERE prev_position IS NOT NULL
      AND prev_lap = lap - 1           -- consecutive laps
      AND prev_lap >= 1                -- exclude start movement (lap 0 ➜ 1)
      -- discard if a pit stop happened on either of the two laps (any driver)
      AND NOT EXISTS (
            SELECT 1 FROM pit_laps pl
            WHERE pl.race_id = dl.race_id
              AND pl.lap IN (dl.prev_lap , dl.lap)
      )
      -- discard if a retirement happened on either of the two laps
      AND NOT EXISTS (
            SELECT 1 FROM retire_laps rl
            WHERE rl.race_id = dl.race_id
              AND rl.lap IN (dl.prev_lap , dl.lap)
      )
),
/* aggregate overtakes made vs. lost for every driver                            */
driver_totals AS (
    SELECT
        driver_id,
        SUM(CASE WHEN delta > 0 THEN  delta ELSE 0 END) AS overtakes,
        SUM(CASE WHEN delta < 0 THEN -delta ELSE 0 END) AS overtaken
    FROM clean_changes
    GROUP BY driver_id
)
/* drivers who have been overtaken more times than they overtook others          */
SELECT
    d.forename || ' ' || d.surname AS full_name
FROM driver_totals t
JOIN drivers d ON d.driver_id = t.driver_id
WHERE t.overtaken > t.overtakes
ORDER BY full_name;