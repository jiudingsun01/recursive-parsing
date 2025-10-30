SELECT
  mp.country_name,
  SUM(mpas.population) AS population_under_20,
  mp.midyear_population,
  100 * SUM(mpas.population) / mp.midyear_population AS pct_population_under_20
FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific` mpas
JOIN `bigquery-public-data.census_bureau_international.midyear_population` mp
  ON mpas.country_code = mp.country_code
  AND mpas.year = mp.year
WHERE mpas.year = 2020
  AND mp.year = 2020
  AND mpas.age < 20
GROUP BY mp.country_name, mp.midyear_population
ORDER BY pct_population_under_20 DESC
LIMIT 10