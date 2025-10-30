SELECT 
  EXTRACT(YEAR FROM DATE(date)) AS year,
  AVG(avg_symptom_anosmia) AS avg_weekly_search_frequency
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_002023_9a389c3c`
WHERE EXTRACT(YEAR FROM DATE(date)) IN (2019, 2020)
GROUP BY year
ORDER BY year