SELECT
  b.country_name,
  b.net_migration
FROM
  `bigquery-public-data.census_bureau_international.birth_death_growth_rates` AS b
JOIN
  `bigquery-public-data.census_bureau_international.country_names_area` AS a
ON
  b.country_code = a.country_code
WHERE
  b.year = 2017
  AND a.country_area > 500            -- only countries/areas larger than 500 sq km
  AND b.net_migration IS NOT NULL     -- ensure migration data exists
ORDER BY
  b.net_migration DESC                -- highest net migration first
LIMIT 3;