SELECT
  start_station_id,
  start_station_name,
  ROUND(start_station_latitude, 3) AS start_station_latitude_rounded,
  ROUND(start_station_longitude, 3) AS start_station_longitude_rounded,
  end_station_id,
  end_station_name,
  end_station_latitude,
  end_station_longitude,
  COUNT(*) AS trip_count,
  ROUND(AVG(tripduration) / 60, 2) AS avg_trip_duration_minutes
FROM
  `bigquery-public-data.new_york.citibike_trips`
WHERE
  EXTRACT(YEAR FROM starttime) = 2016
GROUP BY
  start_station_id,
  start_station_name,
  start_station_latitude,
  start_station_longitude,
  end_station_id,
  end_station_name,
  end_station_latitude,
  end_station_longitude
ORDER BY
  trip_count DESC
LIMIT
  20