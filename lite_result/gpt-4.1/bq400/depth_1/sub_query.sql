SELECT
  trip_id,
  MIN(clay_departure_time) AS earliest_clay_departure_time,
  MAX(sacramento_arrival_time) AS latest_sacramento_arrival_time
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_001317_4efbcddd`
WHERE
  clay_stop_sequence < sacramento_stop_sequence
GROUP BY
  trip_id