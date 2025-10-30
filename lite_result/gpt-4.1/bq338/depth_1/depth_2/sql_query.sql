SELECT 
  geo_id, 
  pct_change_pop, 
  abs_change_median_income, 
  pct_change_pop_rank, 
  abs_change_median_income_rank
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_010642_c111de85`
WHERE pct_change_pop_rank <= 20
  AND abs_change_median_income_rank <= 20