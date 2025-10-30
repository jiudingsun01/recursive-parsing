SELECT 
  a.country_name,
  SAFE_DIVIDE(SUM(a.population), p.midyear_population) * 100 AS percent_under_25
FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific` a
JOIN `bigquery-public-data.census_bureau_international.midyear_population` p
  ON a.country_code = p.country_code AND a.year = p.year
WHERE a.year = 2017
  AND a.age < 25
GROUP BY a.country_name, p.midyear_population
ORDER BY percent_under_25 DESC
LIMIT 1