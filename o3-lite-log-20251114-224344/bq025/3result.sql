WITH under20 AS (
  -- Total population aged 0-19 (both sexes) in 2020
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(population) AS population_under20
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2020
    AND age < 20                -- ages 0-19
  GROUP BY
    country_code
),
total_pop AS (
  -- Total mid-year population (both sexes) in 2020
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    MAX(midyear_population) AS total_population    -- use MAX in case of duplicates
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2020
  GROUP BY
    country_code
)
SELECT
  u.country_name,
  u.population_under20,
  t.total_population,
  ROUND(100 * u.population_under20 / t.total_population, 4) AS percentage_under20
FROM under20 AS u
JOIN total_pop AS t
  ON u.country_code = t.country_code
WHERE t.total_population > 0
ORDER BY
  percentage_under20 DESC
LIMIT 10;