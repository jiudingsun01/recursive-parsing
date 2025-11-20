WITH
-- keep only the “Race” laps from lap-by-lap positions
pos AS (
    SELECT
        lp."race_id",
        lp."driver_id",
        lp."lap",
        lp."position"
    FROM "lap_positions" lp
    WHERE lp."lap_type" = 'Race'
),

-- consecutive-lap position changes, starting from lap 2
lap_diffs AS (
    SELECT
        p2."race_id",
        p2."driver_id",
        p2."lap",
        (p2."position" - p1."position")               AS delta          -- +ve : lost places, ‑ve : gained places
    FROM pos p2
    JOIN pos p1
      ON p1."race_id" = p2."race_id"
     AND p1."driver_id" = p2."driver_id"
     AND p1."lap"       = p2."lap" - 1
    WHERE p2."lap" >= 2                               -- ignore start lap movements
),

-- laps in which a driver was in the pits
pit_laps AS (
    SELECT DISTINCT
           ps."race_id",
           ps."driver_id",
           ps."lap"
    FROM "pit_stops" ps
),

-- retirement lap for each driver/race
ret AS (
    SELECT
        r."race_id",
        r."driver_id",
        r."lap" AS retire_lap
    FROM "retirements" r
),

-- keep only on-track (non-pit, non-retirement) position changes
clean_diffs AS (
    SELECT ld.*
    FROM lap_diffs ld
    LEFT JOIN pit_laps pl
           ON pl."race_id" = ld."race_id"
          AND pl."driver_id" = ld."driver_id"
          AND pl."lap" IN (ld."lap", ld."lap" - 1)    -- pit entry or exit laps
    LEFT JOIN ret
           ON ret."race_id" = ld."race_id"
          AND ret."driver_id" = ld."driver_id"
          AND ret."retire_lap" <= ld."lap"            -- laps after (or at) retirement
    WHERE pl."lap" IS NULL                            -- exclude pit-affected laps
      AND ret."retire_lap" IS NULL                    -- exclude after retirement
      AND ld.delta <> 0                               -- only where a change happened
),

-- count overtakes made (negative delta) and suffered (positive delta)
driver_totals AS (
    SELECT
        "driver_id",
        SUM(CASE WHEN delta < 0 THEN -delta ELSE 0 END) AS overtakes_made,
        SUM(CASE WHEN delta > 0 THEN  delta ELSE 0 END) AS overtakes_suffered
    FROM clean_diffs
    GROUP BY "driver_id"
)

-- final selection: drivers overtaken more times than they overtook
SELECT
    COALESCE(de."full_name", de."forename" || ' ' || de."surname") AS full_name
FROM driver_totals dt
JOIN "drivers_ext" de
  ON de."driver_id" = dt."driver_id"
WHERE dt.overtakes_suffered > dt.overtakes_made
ORDER BY full_name;