WITH clean_lap_positions AS (
    -- keep only normal race-lap records (no pit in/out etc.) and ignore the first lap
    SELECT
        race_id,
        driver_id,
        lap,
        position,
        lap_type
    FROM lap_positions
    WHERE lap > 1                     -- ignore start-lap movements
      AND lap_type = 'Race'           -- exclude pit-in / pit-out / other non-race types
),
position_deltas AS (
    -- compare every driver's position with the position on the previous lap
    SELECT
        race_id,
        driver_id,
        lap,
        position,
        LAG(position) OVER (
            PARTITION BY race_id, driver_id
            ORDER BY lap
        ) AS prev_position
    FROM clean_lap_positions
),
overtake_counts AS (
    -- turn position changes into “overtakes made” and “overtakes suffered”
    SELECT
        driver_id,
        SUM(
            CASE
                WHEN prev_position IS NOT NULL AND prev_position - position > 0
                    THEN prev_position - position     -- positions gained  ⇒ overtakes made
                ELSE 0
            END
        ) AS overtakes_made,

        SUM(
            CASE
                WHEN prev_position IS NOT NULL AND position - prev_position > 0
                    THEN position - prev_position     -- positions lost ⇒ overtaken by others
                ELSE 0
            END
        ) AS overtakes_suffered
    FROM position_deltas
    GROUP BY driver_id
),
drivers_losing_more_positions AS (
    SELECT driver_id
    FROM overtake_counts
    WHERE overtakes_suffered > overtakes_made          -- more losses than gains
)
SELECT
    de.full_name
FROM drivers_ext AS de
JOIN drivers_losing_more_positions AS dl
  ON de.driver_id = dl.driver_id
ORDER BY de.full_name;