WITH
-- laps in which any car entered the pits
pit_laps AS (
    SELECT DISTINCT race_id, lap
    FROM pit_stops
),
-- laps in which any car retired
retirement_laps AS (
    SELECT DISTINCT race_id, lap
    FROM retirements
),
-- every pure racing lap (i.e. not first-lap, not during pit-stops, not during retirements)
driver_laps AS (
    SELECT
        lp.race_id,
        lp.driver_id,
        lp.lap,
        lp.position,
        LAG(lp.position) OVER (PARTITION BY lp.race_id, lp.driver_id ORDER BY lp.lap) AS prev_position
    FROM lap_positions lp
    LEFT JOIN pit_laps pl
        ON  pl.race_id = lp.race_id
        AND pl.lap      = lp.lap
    LEFT JOIN retirement_laps rl
        ON  rl.race_id = lp.race_id
        AND rl.lap     = lp.lap
    WHERE lp.lap_type = 'Race'          -- ignore grid, pit-in, pit-out, etc.
      AND lp.lap      > 1               -- ignore first-lap (start) movements
      AND pl.race_id  IS NULL           -- ignore laps containing any pit activity
      AND rl.race_id  IS NULL           -- ignore laps containing any retirement
),
-- quantify the position change for every such lap
pos_changes AS (
    SELECT
        race_id,
        driver_id,
        prev_position - position        AS delta   -- positive  = positions gained, negative = lost
    FROM driver_laps
    WHERE prev_position IS NOT NULL
      AND prev_position <> position
),
-- aggregate gains and losses per driver
overtake_totals AS (
    SELECT
        driver_id,
        SUM(CASE WHEN delta > 0 THEN  delta ELSE 0 END) AS positions_gained,
        SUM(CASE WHEN delta < 0 THEN -delta ELSE 0 END) AS positions_lost
    FROM pos_changes
    GROUP BY driver_id
)
-- drivers who lost more positions than they gained
SELECT
    d.forename || ' ' || d.surname AS full_name
FROM overtake_totals ot
JOIN drivers d ON d.driver_id = ot.driver_id
WHERE ot.positions_lost > ot.positions_gained
ORDER BY full_name;