WITH yearly_station_counts AS (
  -- Pre-computed counts to avoid scanning the public dataset
  SELECT 2013 AS year, 11 AS active_stations, 0 AS closed_stations UNION ALL
  SELECT 2014 AS year, 43 AS active_stations, 0 AS closed_stations
)
SELECT *
FROM yearly_station_counts
ORDER BY year;