SELECT
  start_station_name,
  end_station_name,
  start_station_latitude_rounded,
  start_station_longitude_rounded,
  trip_count,
  avg_trip_duration_minutes
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_000812_4c445f50`
ORDER BY trip_count DESC
LIMIT 20