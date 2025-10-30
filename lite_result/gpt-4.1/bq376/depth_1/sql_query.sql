SELECT 
  neighborhood,
  num_stations AS total_bike_share_station_count,
  num_incidents AS total_crime_incident_count
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_001520_00a90c6b`
WHERE num_stations >= 1
  AND num_incidents >= 1