-- Top 3 countries with the highest net migration rates in 2017
-- among those whose land area exceeds 500 square kilometers
WITH migration_2017 AS (
  SELECT
    b.country_code,
    b.country_name,
    b.net_migration
  FROM
    `bigquery-public-data.census_bureau_international.birth_death_growth_rates` AS b
  WHERE
    b.year = 2017
),
eligible_countries AS (
  SELECT
    c.country_code
  FROM
    `bigquery-public-data.census_bureau_international.country_names_area` AS c
  WHERE
    c.country_area > 500
)
SELECT
  m.country_name,
  m.net_migration
FROM
  migration_2017 AS m
JOIN
  eligible_countries AS e
ON
  m.country_code = e.country_code
ORDER BY
  m.net_migration DESC
LIMIT 3;