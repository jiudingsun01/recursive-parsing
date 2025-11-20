WITH
-- positions for the grid (lap = 0) and the first five racing laps
pos AS (
    SELECT 
        race_id,
        driver_id,
        lap,
        position
    FROM lap_positions
    WHERE lap BETWEEN 0 AND 5
),

-- compare every driver’s position with the previous lap
lap_changes AS (
    SELECT
        race_id,
        driver_id,
        lap,
        position,
        LAG(position) OVER (
            PARTITION BY race_id, driver_id
            ORDER BY lap
        ) AS prev_position
    FROM pos
),

-- only keep laps where the driver’s position improved (an overtake)
overtakes AS (
    SELECT
        race_id,
        driver_id,
        lap,
        prev_position - position AS gained_places       -- positive value
    FROM lap_changes
    WHERE prev_position IS NOT NULL
      AND prev_position > position                      -- position improved
),

-- aggregate all pieces we need
agg AS (
    SELECT
        COALESCE((SELECT SUM(gained_places) FROM overtakes),0)            AS total_overtakes,
        COALESCE((SELECT SUM(gained_places) FROM overtakes WHERE lap = 1),0)      AS start_overtakes,
        COALESCE((SELECT COUNT(*)        FROM pit_stops  WHERE lap BETWEEN 1 AND 5),0) AS pit_overtakes,
        COALESCE((SELECT COUNT(*)        FROM retirements WHERE lap BETWEEN 1 AND 5),0) AS retirement_overtakes
)

-- final breakdown
SELECT 'retirements'        AS category, retirement_overtakes                              AS overtake_count FROM agg
UNION ALL
SELECT 'pit stops',             pit_overtakes                                              FROM agg
UNION ALL
SELECT 'start-related',         start_overtakes                                            FROM agg
UNION ALL
SELECT 'standard on-track',     total_overtakes - start_overtakes - pit_overtakes - retirement_overtakes
FROM agg;