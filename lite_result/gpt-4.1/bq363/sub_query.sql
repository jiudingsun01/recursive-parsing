WITH trip_minutes_stats AS (
  SELECT
    CAST(FLOOR(trip_seconds / 60) AS INT64) AS trip_minutes,
    COUNT(*) AS trip_count,
    AVG(fare) AS avg_fare
  FROM
    `bigquery-public-data.chicago_taxi_trips.taxi_trips`
  WHERE
    trip_seconds BETWEEN 60 AND 3000
  GROUP BY
    trip_minutes
)
SELECT
  trip_minutes,
  trip_count,
  avg_fare
FROM
  trip_minutes_stats
ORDER BY
  trip_minutes