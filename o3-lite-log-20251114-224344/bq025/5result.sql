WITH under20 AS (
  -- population under 20 years old (ages 0-19), both sexes
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(population) AS pop_under20
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2020
    AND age < 20
  GROUP BY country_code
),
total_pop AS (
  -- total mid-year population, both sexes
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(midyear_population) AS total_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2020
  GROUP BY country_code
)
SELECT
  t.country_name,
  u.pop_under20,
  t.total_population,
  ROUND(u.pop_under20 / t.total_population * 100, 4) AS pct_under20
FROM total_pop t
JOIN under20 u
  ON t.country_code = u.country_code
WHERE t.total_population > 0
ORDER BY pct_under20 DESC
LIMIT 10;