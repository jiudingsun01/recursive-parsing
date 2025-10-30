SELECT
  year,
  month,
  (
    ABS(avg_air_temperature - avg_wetbulb_temperature) +
    ABS(avg_air_temperature - avg_dewpoint_temperature) +
    ABS(avg_air_temperature - avg_sea_surface_temperature) +
    ABS(avg_wetbulb_temperature - avg_dewpoint_temperature) +
    ABS(avg_wetbulb_temperature - avg_sea_surface_temperature) +
    ABS(avg_dewpoint_temperature - avg_sea_surface_temperature)
  ) AS sum_of_abs_differences
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251029_234937_03685b6d`
ORDER BY sum_of_abs_differences ASC
LIMIT 3