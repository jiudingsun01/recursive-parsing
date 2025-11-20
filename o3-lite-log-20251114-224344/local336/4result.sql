WITH
/* 1.  Start-related position changes (lap-0 → lap-1)              */
start_related AS (
    SELECT
        COALESCE( SUM(
            CASE WHEN lp0."position" > lp1."position" THEN 1 ELSE 0 END
        ), 0) AS cnt
    FROM   "lap_positions" lp0
    JOIN   "lap_positions" lp1
           ON lp1."race_id"   = lp0."race_id"
          AND lp1."driver_id" = lp0."driver_id"
          AND lp0."lap"       = 0
          AND lp1."lap"       = 1
),
/* 2.  Standard on-track passes (laps 2-5, lap-to-lap improvements) */
standard_passes AS (
    SELECT
        COALESCE( SUM(
            CASE WHEN lp_prev."position" > lp_cur."position" THEN 1 ELSE 0 END
        ), 0) AS cnt
    FROM   "lap_positions" lp_cur
    JOIN   "lap_positions" lp_prev
           ON lp_prev."race_id"   = lp_cur."race_id"
          AND lp_prev."driver_id" = lp_cur."driver_id"
          AND lp_prev."lap"       = lp_cur."lap" - 1
    WHERE  lp_cur."lap" BETWEEN 2 AND 5
           /* keep only normal race laps                            */
      AND (lp_cur."lap_type" IS NULL
           OR LOWER(lp_cur."lap_type") LIKE '%race%')
),
/* 3.  Pit-stop position changes (any stop made in laps 1-5)        */
pit_overtakes AS (
    SELECT COALESCE(COUNT(*), 0) AS cnt
    FROM   "pit_stops"
    WHERE  "lap" BETWEEN 1 AND 5
),
/* 4.  Retirements in the opening five laps                         */
ret_overtakes AS (
    SELECT COALESCE(COUNT(*), 0) AS cnt
    FROM   "retirements"
    WHERE  "lap" <= 5
)
SELECT
    (SELECT cnt FROM ret_overtakes)    AS retirements,
    (SELECT cnt FROM pit_overtakes)    AS pit_stops,
    (SELECT cnt FROM start_related)    AS start_related,
    (SELECT cnt FROM standard_passes)  AS standard_on_track;