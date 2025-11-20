WITH
-- laps in which a driver is in the pit-lane (either entering or exiting)
pit_laps AS (
    SELECT DISTINCT
           ps."race_id",
           ps."driver_id",
           ps."lap"
    FROM "pit_stops" ps
),
-- first lap on which each driver retired in every race
retired_on AS (
    SELECT
        r."race_id",
        r."driver_id",
        MIN(r."lap") AS retire_lap
    FROM "retirements" r
    GROUP BY r."race_id",
             r."driver_id"
),
-- keep only normal race-type laps
race_laps AS (
    SELECT
        lp."race_id",
        lp."driver_id",
        lp."lap",
        lp."position"
    FROM "lap_positions" lp
    WHERE lp."lap_type" = 'Race'
),
-- compare each lap with the previous lap for the same driver & race
lap_changes AS (
    SELECT
        cur."race_id",
        cur."driver_id",
        cur."lap",
        prev."position"                AS prev_pos,
        cur."position"                 AS curr_pos
    FROM race_laps cur
    JOIN race_laps prev
         ON  prev."race_id"   = cur."race_id"
         AND prev."driver_id" = cur."driver_id"
         AND prev."lap"       = cur."lap" - 1
    WHERE cur."lap" > 1                      -- exclude first-lap (start) moves
      AND cur."position" <> prev."position"  -- keep only actual changes
),
-- remove laps influenced by pit stops or by retirements
clean_changes AS (
    SELECT lc.*
    FROM   lap_changes lc
    LEFT JOIN pit_laps p_now
           ON p_now."race_id"   = lc."race_id"
          AND p_now."driver_id" = lc."driver_id"
          AND p_now."lap"       = lc."lap"
    LEFT JOIN pit_laps p_prev
           ON p_prev."race_id"   = lc."race_id"
          AND p_prev."driver_id" = lc."driver_id"
          AND p_prev."lap"       = lc."lap" - 1
    LEFT JOIN retired_on ro
           ON ro."race_id"   = lc."race_id"
          AND ro."driver_id" = lc."driver_id"
    WHERE p_now."race_id"  IS NULL            -- no pit on current lap
      AND p_prev."race_id" IS NULL            -- no pit on previous lap
      AND (ro."retire_lap" IS NULL OR ro."retire_lap" > lc."lap")  -- not after retirement
),
-- count positions gained (overtakes) and lost (being overtaken)
driver_totals AS (
    SELECT
        "driver_id",
        SUM(CASE WHEN prev_pos > curr_pos THEN prev_pos - curr_pos ELSE 0 END) AS overtakes,
        SUM(CASE WHEN prev_pos < curr_pos THEN curr_pos - prev_pos ELSE 0 END) AS overtaken
    FROM clean_changes
    GROUP BY "driver_id"
)
-- return drivers who were overtaken more than they overtook
SELECT
    d."forename" || ' ' || d."surname" AS full_name
FROM   driver_totals dt
JOIN   "drivers" d ON d."driver_id" = dt."driver_id"
WHERE  dt."overtaken" > dt."overtakes"
ORDER BY full_name;