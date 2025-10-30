SELECT
  year,
  avg_annual_wage,
  annual_cpi
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_013202_6473e3b8`
WHERE year IN ('1998', '2017')