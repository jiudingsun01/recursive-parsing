-- Top 3 countries with the highest net migration rate in 2017
-- (considering only countries/areas larger than 500 square kilometers)

SELECT
  b.country_name,
  b.net_migration AS migration_rate_per_1000
FROM `bigquery-public-data.census_bureau_international.birth_death_growth_rates` AS b
JOIN `bigquery-public-data.census_bureau_international.country_names_area` AS a
  ON b.country_code = a.country_code
WHERE
  b.year = 2017
  AND a.country_area > 500         -- only countries/areas larger than 500 km²
  AND b.net_migration IS NOT NULL  -- ensure the rate is available
ORDER BY
  b.net_migration DESC             -- highest net migration first
LIMIT 3;