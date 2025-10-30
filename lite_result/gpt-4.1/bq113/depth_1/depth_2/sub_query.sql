SELECT
  area_fips,
  avg_empl_2000,
  avg_empl_2018,
  SAFE_DIVIDE(avg_empl_2018 - avg_empl_2000, avg_empl_2000) * 100 AS percentage_increase
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_012913_ca97d61a`