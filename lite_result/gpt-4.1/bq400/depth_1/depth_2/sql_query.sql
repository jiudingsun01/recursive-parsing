SELECT
  t.route_id,
  t.trip_headsign,
  FORMAT_TIME('%H:%M:%S', MIN(sub.earliest_clay_departure_time)) AS earliest_clay_departure_time,
  FORMAT_TIME('%H:%M:%S', MAX(sub.latest_sacramento_arrival_time)) AS latest_sacramento_arrival_time
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_001339_0d802e1a` sub
JOIN `bigquery-public-data.san_francisco_transit_muni.trips` t
  ON CAST(sub.trip_id AS STRING) = t.trip_id
GROUP BY
  t.route_id,
  t.trip_headsign