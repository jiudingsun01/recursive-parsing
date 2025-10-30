SELECT
  t1.company,
  t1.month AS earlier_month,
  t2.month AS later_month,
  t1.trip_count AS earlier_month_trip_count,
  t2.trip_count AS later_month_trip_count,
  t2.trip_count - t1.trip_count AS monthly_increase
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_013305_4d6e2fc6` t1
JOIN `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_013305_4d6e2fc6` t2
  ON t1.company = t2.company
  AND t1.year = 2018
  AND t2.year = 2018
  AND t2.month = t1.month + 1
ORDER BY
  t1.company,
  t1.month