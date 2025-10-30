SELECT
  start_station_name,
  start_station_latitude_rounded,
  start_station_longitude_rounded,
  avg_trip_duration_minutes
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_000840_b28d084a`
ORDER BY trip_count DESC
LIMIT 20