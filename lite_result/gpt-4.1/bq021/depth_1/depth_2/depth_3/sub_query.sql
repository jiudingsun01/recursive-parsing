SELECT 
  start_station_name,
  start_station_latitude_rounded,
  start_station_longitude_rounded,
  avg_trip_duration_minutes
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_2_20251030_000906_4fed6de6`
ORDER BY avg_trip_duration_minutes DESC
LIMIT 20