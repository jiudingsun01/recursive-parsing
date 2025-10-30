SELECT 
  state_name,
  ABS(rainy_accidents - clear_accidents) AS accident_difference
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_014225_1c2e67e8`
ORDER BY accident_difference DESC
LIMIT 3