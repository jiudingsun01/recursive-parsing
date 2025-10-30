SELECT
  trip_minutes,
  trip_count,
  avg_fare,
  NTILE(10) OVER (ORDER BY trip_minutes ASC) AS quantile_group
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_013428_b22f9129`