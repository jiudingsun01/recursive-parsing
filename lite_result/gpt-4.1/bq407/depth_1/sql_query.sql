SELECT 
  county_name,
  state,
  median_age,
  total_pop,
  cases_per_100k,
  deaths_per_100k,
  case_fatality_rate_percentage
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_002249_83323c80`
ORDER BY case_fatality_rate_percentage DESC
LIMIT 3