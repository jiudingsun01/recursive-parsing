SELECT 
  ROUND(MAX(avg_speed), 1) AS highest_avg_speed_mps
FROM (
  SELECT 
    (distance_meters / duration_sec) AS avg_speed
  FROM (
    SELECT 
      t.trip_id,
      t.duration_sec,
      ST_DISTANCE(t.start_station_geom, t.end_station_geom) AS distance_meters,
      si.region_id
    FROM `bigquery-public-data.san_francisco_bikeshare.bikeshare_trips` t
    JOIN `bigquery-public-data.san_francisco_bikeshare.bikeshare_station_info` si
      ON CAST(t.start_station_id AS STRING) = si.station_id
    WHERE t.duration_sec > 0
  ) trips_with_distance
  JOIN `bigquery-public-data.san_francisco_bikeshare.bikeshare_regions` r
    ON trips_with_distance.region_id = r.region_id
  WHERE r.name = "Berkeley"
    AND distance_meters > 1000
)