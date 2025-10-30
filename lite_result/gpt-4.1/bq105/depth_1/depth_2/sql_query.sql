SELECT 
  t2.year_of_crash,
  t2.state_name,
  t2.distracted_accident_count,
  t1.population_2010,
  SAFE_DIVIDE(t2.distracted_accident_count * 100000, t1.population_2010) AS accident_rate_per_100k
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_014039_80d66af9` t2
JOIN `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_014121_2cc9c7b3` t1
  ON t2.state_name = t1.state_name
QUALIFY ROW_NUMBER() OVER (PARTITION BY t2.year_of_crash ORDER BY SAFE_DIVIDE(t2.distracted_accident_count * 100000, t1.population_2010) DESC) <= 5
ORDER BY t2.year_of_crash, accident_rate_per_100k DESC