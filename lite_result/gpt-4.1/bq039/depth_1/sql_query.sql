SELECT 
  pickup_zone.zone_name AS pickup_zone_name,
  dropoff_zone.zone_name AS dropoff_zone_name,
  t.trip_duration_seconds,
  t.driving_speed_mph,
  t.tip_rate_percent
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_001117_72f65f1f` t
LEFT JOIN `bigquery-public-data.new_york_taxi_trips.taxi_zone_geom` pickup_zone
  ON t.pickup_location_id = pickup_zone.zone_id
LEFT JOIN `bigquery-public-data.new_york_taxi_trips.taxi_zone_geom` dropoff_zone
  ON t.dropoff_location_id = dropoff_zone.zone_id