SELECT 
  AVG(TIMESTAMP_DIFF(t.dropoff_datetime, t.pickup_datetime, MINUTE)) AS avg_trip_duration_minutes
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2016` t
JOIN `bigquery-public-data.new_york_taxi_trips.taxi_zone_geom` pz
  ON t.pickup_location_id = pz.zone_id
JOIN `bigquery-public-data.new_york_taxi_trips.taxi_zone_geom` dz
  ON t.dropoff_location_id = dz.zone_id
WHERE 
  t.pickup_datetime >= TIMESTAMP('2016-02-01')
  AND t.pickup_datetime < TIMESTAMP('2016-02-08 00:00:00')
  AND TIMESTAMP_DIFF(t.dropoff_datetime, t.pickup_datetime, SECOND) > 0
  AND t.passenger_count > 3
  AND t.trip_distance >= 10
  AND pz.borough = 'Brooklyn'
  AND dz.borough = 'Brooklyn'