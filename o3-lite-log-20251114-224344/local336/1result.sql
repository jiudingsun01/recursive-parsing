-- Count overtakes in the first five laps of every race, broken down by category.
-- Assumptions based on schema:
-- 1. Table lap_positions keeps the position of every driver at every lap with a column "lap_type"
--    already tagging why a positional change happened:
--      a) 'Start' (or starts with 'Starting')        -> start-related overtake
--      b) 'Pit'   (or starts with 'Pit')             -> pit-stop overtake
--      c) 'Retire' (or starts with 'Retire')         -> retirement-related overtake
--      d) 'Race'                                     -> standard on-track pass
-- 2. An “overtake” is counted when a driver’s ranking improves (position number decreases)
--    from one stored “lap_positions” snapshot to the next *within the same race* and
--    within laps 0-5 inclusive.
--
-- The query:
WITH first_five AS (
    -- Keep only laps 0-5
    SELECT
        race_id,
        driver_id,
        lap,
        position,
        COALESCE(lap_type, 'Race') AS lap_type,
        LEAD(position) OVER (PARTITION BY race_id, driver_id ORDER BY lap)      AS next_pos,
        LEAD(lap_type) OVER (PARTITION BY race_id, driver_id ORDER BY lap)      AS next_type
    FROM lap_positions
    WHERE lap BETWEEN 0 AND 5          -- first five laps (lap 0 = grid, 1-5 = race laps)
),
moves AS (
    -- consider only improvements (overtakes) between consecutive laps ≤5
    SELECT
        race_id,
        driver_id,
        lap,
        position     AS pos_from,
        next_pos     AS pos_to,
        next_type
    FROM first_five
    WHERE next_pos IS NOT NULL
      AND next_pos < position          -- better (numerically smaller) position ⇒ overtake
),
classified AS (
    SELECT
        CASE
            WHEN lower(next_type) LIKE 'retire%'  THEN 'retirements'
            WHEN lower(next_type) LIKE 'pit%'     THEN 'pit stops'
            WHEN lower(next_type) LIKE 'starting%' THEN 'start-related overtakes'
            ELSE 'standard on-track passes'
        END AS category
    FROM moves
)
SELECT
    category,
    COUNT(*) AS overtake_count
FROM classified
GROUP BY category;