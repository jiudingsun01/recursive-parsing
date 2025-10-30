SELECT 
  ((t2020.avg_weekly_search_frequency - t2019.avg_weekly_search_frequency) / t2019.avg_weekly_search_frequency) * 100 AS percentage_change
FROM 
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_002039_760d16de` t2019
JOIN 
  `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_1_20251030_002039_760d16de` t2020
ON 1=1
WHERE t2019.year = 2019 AND t2020.year = 2020