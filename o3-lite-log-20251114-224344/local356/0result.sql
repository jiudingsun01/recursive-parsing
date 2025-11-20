WITH lap_changes AS (
    /* 1. Work out how each driver’s position changes from one lap to the next
          – only count normal race laps
          – ignore the first lap (grid starts / start-moves)                         */
    SELECT
        cur.race_id,
        cur.driver_id,
        cur.lap,
        prv.position  AS prev_pos,
        cur.position  AS cur_pos,
        (prv.position - cur.position) AS delta               -- +ve : places gained, -ve : places lost
    FROM       lap_positions cur
    INNER JOIN lap_positions prv
           ON  prv.race_id  = cur.race_id
           AND prv.driver_id = cur.driver_id
           AND prv.lap       = cur.lap - 1
    WHERE cur.lap      > 1                      -- skip lap-1 “start” movements
      AND cur.lap_type = 'Race'                 -- exclude pit-in/out, retirements, etc.
      AND prv.lap_type = 'Race'
),
driver_stats AS (
    /* 2. Aggregate gains / losses per driver across the whole data set             */
    SELECT
        driver_id,
        SUM( CASE WHEN delta > 0 THEN  delta ELSE 0 END ) AS overtakes_made,
        SUM( CASE WHEN delta < 0 THEN -delta ELSE 0 END ) AS times_overtaken
    FROM lap_changes
    GROUP BY driver_id
),
neg_net AS (
    /* 3. Keep the drivers who were overtaken more often than they overtook         */
    SELECT driver_id
    FROM   driver_stats
    WHERE  times_overtaken > overtakes_made
)

SELECT DISTINCT d.full_name
FROM   neg_net  n
JOIN   drivers_ext d
       ON d.driver_id = n.driver_id
ORDER  BY d.full_name;