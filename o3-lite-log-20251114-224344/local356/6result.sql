WITH race_lap_changes AS (
    /*  Compare every driver’s position on consecutive race laps, 
        ignoring the grid-to-lap-1 change (start), 
        and any laps that are NOT classified purely as “Race” 
        (thus excluding pit-in / pit-out etc.). */
    SELECT  cur."race_id",
            cur."driver_id",
            cur."lap",
            prev."position" AS prev_pos,
            cur."position" AS cur_pos
    FROM    "lap_positions" AS cur
    JOIN    "lap_positions" AS prev
             ON  prev."race_id"  = cur."race_id"
             AND prev."driver_id"= cur."driver_id"
             AND prev."lap"      = cur."lap" - 1
    WHERE   cur."lap_type"  = 'Race'
      AND   prev."lap_type" = 'Race'
      AND   cur."lap"       > 1            -- exclude first-lap (start) changes
),
driver_overtake_totals AS (
    /*  Count how many places each driver gained (overtakes made)
        and how many they lost (overtakes suffered). */
    SELECT  "driver_id",
            SUM( CASE WHEN cur_pos < prev_pos THEN prev_pos - cur_pos ELSE 0 END ) AS overtakes_made,
            SUM( CASE WHEN cur_pos > prev_pos THEN cur_pos - prev_pos ELSE 0 END ) AS overtakes_suffered
    FROM    race_lap_changes
    GROUP BY "driver_id"
)
SELECT  drv."forename" || ' ' || drv."surname" AS full_name
FROM    driver_overtake_totals AS ot
JOIN    "drivers"           AS drv  ON drv."driver_id" = ot."driver_id"
WHERE   ot.overtakes_suffered > ot.overtakes_made;