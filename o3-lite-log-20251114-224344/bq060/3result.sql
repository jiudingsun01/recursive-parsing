WITH net_migration_2017 AS (
  SELECT
    b.country_code,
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
    AND a.country_area > 500          -- keep countries larger than 500 km²
    AND b.net_migration IS NOT NULL   -- ensure migration data exists
)
SELECT
  country_name,
  net_migration
FROM
  net_migration_2017
ORDER BY
  net_migration DESC
LIMIT 3;