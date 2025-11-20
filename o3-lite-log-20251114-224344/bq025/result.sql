WITH
-- 1. Population under 20 years old in 2020 (both sexes)
pop_under_20 AS (
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,           -- country_name is the same for a given code
    SUM(population) AS population_under_20             -- ages 0-19, both sexes
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE
    year = 2020
    AND age BETWEEN 0 AND 19
  GROUP BY
    country_code
),

-- 2. Total mid-year population in 2020 (both sexes)
total_pop AS (
  SELECT
    country_code,
    country_name,
    midyear_population AS total_population
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE
    year = 2020
)

-- 3. Combine and rank by share of population under 20
SELECT
  t.country_name,
  p.population_under_20,
  t.total_population,
  ROUND( 100 * p.population_under_20 / t.total_population , 4) AS pct_under_20
FROM
  pop_under_20  p
JOIN
  total_pop     t
USING (country_code)
WHERE
  t.total_population > 0         -- safeguard against division by zero
ORDER BY
  pct_under_20 DESC
LIMIT 10;