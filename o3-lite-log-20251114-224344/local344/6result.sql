/*  
  Count every instance in which a driver’s relative position to
  the car in front changes from one lap to the next (i.e. an
  “overtake”), for all races that contain pit-stop data.  
  The lap_positions table already tags every detected position
  change with a cause in the column “lap_type”.  
  These tags include on-track passes, pit-stop in / out shuffles,
  retirements, and start-lap changes.

  Step-by-step:
    1) Use only races where pit data exist (races_ext.is_pit_data_available = 1).
    2) From lap_positions, take every recorded position-change line
       (there is one such line for every detected change and its cause).
    3) Aggregate the number of occurrences per lap_type = “overtake type”.
*/

SELECT
       lp.lap_type          AS overtake_type,
       COUNT(*)             AS num_overtakes
FROM   lap_positions   lp
JOIN   races_ext       r   ON r.race_id = lp.race_id
WHERE  r.is_pit_data_available = 1          -- only races with pit data
  AND  lp.lap_type IS NOT NULL              -- defensive: ignore un-typed rows
GROUP BY
       lp.lap_type
ORDER BY
       num_overtakes DESC,
       overtake_type;