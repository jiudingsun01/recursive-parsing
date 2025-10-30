SELECT
  CONCAT(
    FORMAT_TIMESTAMP('%Y%m%d%H%M%S', pickup_datetime),
    '_',
    pickup_location_id,
    '_',
    dropoff_location_id
  ) AS trip_id,
  pickup_location_id,
  dropoff_location_id,
  TIMESTAMP_DIFF(dropoff_datetime, pickup_datetime, SECOND) AS trip_duration_seconds,
  SAFE_DIVIDE(
    trip_distance,
    (TIMESTAMP_DIFF(dropoff_datetime, pickup_datetime, SECOND) / 3600.0)
  ) AS driving_speed_mph,
  SAFE_DIVIDE(tip_amount, fare_amount) * 100 AS tip_rate_percent,
  total_amount
FROM
  `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2016`
WHERE
  pickup_datetime >= '2016-07-01 00:00:00'
  AND pickup_datetime < '2016-07-08 00:00:00'
  AND dropoff_datetime >= '2016-07-01 00:00:00'
  AND dropoff_datetime < '2016-07-08 00:00:00'
  AND passenger_count > 5
  AND trip_distance >= 10
  AND tip_amount >= 0
  AND tolls_amount >= 0
  AND mta_tax >= 0
  AND fare_amount >= 0
  AND total_amount >= 0
  AND dropoff_datetime > pickup_datetime
ORDER BY
  total_amount DESC
LIMIT
  10