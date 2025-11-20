WITH first_five_laps AS (
  SELECT lp.*
  FROM lap_positions lp
  WHERE lp.lap BETWEEN 0 AND 5            -- lap 0 (grid) to lap 5 inclusive
)
SELECT
  SUM(CASE WHEN lp.lap_type = 'Retirement'                          THEN 1 ELSE 0 END) AS retirements,
  SUM(CASE WHEN lp.lap_type = 'Pit Stop'                            THEN 1 ELSE 0 END) AS pit_stops,
  SUM(CASE WHEN lp.lap_type = 'Starting Position - Grid Drop'       THEN 1 ELSE 0 END) AS start_related_overtakes,
  SUM(CASE WHEN lp.lap_type = 'Race'                                THEN 1 ELSE 0 END) AS standard_on_track_passes
FROM first_five_laps lp;