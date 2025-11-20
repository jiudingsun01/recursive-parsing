-- Top 3 countries with the highest net migration rate in 2017 
-- (only countries whose land area exceeds 500 km²)

WITH big_countries AS (
  SELECT
    country_code
  FROM
    `bigquery-public-data.census_bureau_international.country_names_area`
  WHERE
    country_area > 500          -- keep only countries larger than 500 km²
)

SELECT
  r.country_name,
  r.net_migration              AS migration_rate_per_1000
FROM
  `bigquery-public-data.census_bureau_international.birth_death_growth_rates` AS r
JOIN
  big_countries AS b
USING (country_code)
WHERE
  r.year = 2017
  AND r.net_migration IS NOT NULL
ORDER BY
  r.net_migration DESC
LIMIT 3;