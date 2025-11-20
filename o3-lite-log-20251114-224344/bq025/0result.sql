WITH under20 AS (
  SELECT
    country_code,
    country_name,
    SUM(population) AS under20_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2020
    AND age < 20
  GROUP BY country_code, country_name
),
totalpop AS (
  SELECT
    country_code,
    country_name,
    midyear_population AS total_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2020
)
SELECT
  u.country_name,
  u.under20_population,
  t.total_population,
  ROUND(u.under20_population / t.total_population * 100, 4) AS percent_under20
FROM under20 u
JOIN totalpop t
  ON u.country_code = t.country_code
ORDER BY
  percent_under20 DESC
LIMIT 10;