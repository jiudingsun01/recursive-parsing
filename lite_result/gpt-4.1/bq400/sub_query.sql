WITH clay_stops AS (
  SELECT
    st.trip_id,
    st.stop_sequence AS clay_stop_sequence,
    st.departure_time AS clay_departure_time
  FROM `bigquery-public-data.san_francisco_transit_muni.stop_times` st
  JOIN `bigquery-public-data.san_francisco_transit_muni.stops` s
    ON CAST(st.stop_id AS STRING) = s.stop_id
  WHERE s.stop_name = 'Clay St & Drumm St'
),
sacramento_stops AS (
  SELECT
    st.trip_id,
    st.stop_sequence AS sacramento_stop_sequence,
    st.arrival_time AS sacramento_arrival_time
  FROM `bigquery-public-data.san_francisco_transit_muni.stop_times` st
  JOIN `bigquery-public-data.san_francisco_transit_muni.stops` s
    ON CAST(st.stop_id AS STRING) = s.stop_id
  WHERE s.stop_name = 'Sacramento St & Davis St'
)
SELECT
  clay.trip_id,
  clay.clay_stop_sequence,
  sacramento.sacramento_stop_sequence,
  clay.clay_departure_time,
  sacramento.sacramento_arrival_time
FROM clay_stops clay
JOIN sacramento_stops sacramento
  ON clay.trip_id = sacramento.trip_id
WHERE clay.clay_stop_sequence < sacramento.sacramento_stop_sequence
ORDER BY clay.trip_id, clay.clay_stop_sequence