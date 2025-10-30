SELECT
  geo_id,
  pct_change_pop,
  abs_change_median_income,
  RANK() OVER (ORDER BY pct_change_pop DESC) AS pct_change_pop_rank,
  RANK() OVER (ORDER BY abs_change_median_income DESC) AS abs_change_median_income_rank
FROM
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_010601_4cc12531`