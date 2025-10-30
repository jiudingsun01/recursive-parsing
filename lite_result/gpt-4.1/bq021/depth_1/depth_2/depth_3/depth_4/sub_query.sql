SELECT
  b.start_station_name,
  b.start_station_latitude_rounded,
  b.start_station_longitude_rounded,
  b.avg_trip_duration_minutes AS avg_bike_trip_duration_minutes,
  AVG(TIMESTAMP_DIFF(t.dropoff_datetime, t.pickup_datetime, MINUTE)) AS avg_taxi_trip_duration_minutes
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_3_20251030_000933_a3a6c958` b
JOIN `bigquery-public-data.new_york.tlc_yellow_trips_2016` t
  ON ROUND(t.pickup_latitude, 3) = b.start_station_latitude_rounded
  AND ROUND(t.pickup_longitude, 3) = b.start_station_longitude_rounded
  AND ROUND(t.dropoff_latitude, 3) = b.start_station_latitude_rounded
  AND ROUND(t.dropoff_longitude, 3) = b.start_station_longitude_rounded
WHERE t.pickup_latitude IS NOT NULL
  AND t.pickup_longitude IS NOT NULL
  AND t.dropoff_latitude IS NOT NULL
  AND t.dropoff_longitude IS NOT NULL
GROUP BY
  b.start_station_name,
  b.start_station_latitude_rounded,
  b.start_station_longitude_rounded,
  b.avg_trip_duration_minutes
ORDER BY
  b.avg_trip_duration_minutes DESC
LIMIT 20