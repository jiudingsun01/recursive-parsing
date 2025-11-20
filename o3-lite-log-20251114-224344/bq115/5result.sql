WITH under25 AS (
  -- Population under age 25 (ages 0-24, both sexes) in 2017
  SELECT
    country_code,
    SUM(population) AS pop_under_25
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE
    year = 2017
    AND age < 25
  GROUP BY
    country_code
),
total_pop AS (
  -- Total population (all ages, both sexes) in 2017
  SELECT
    country_code,
    country_name,
    midyear_population AS total_population
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE
    year = 2017
)
SELECT
  tp.country_name,
  (u.pop_under_25 / tp.total_population) * 100 AS percent_under_25
FROM
  total_pop tp
JOIN
  under25 u
USING (country_code)
ORDER BY
  percent_under_25 DESC
LIMIT 1;