WITH under25 AS (
  -- population aged 0-24 (both sexes) in 2017
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(population) AS pop_under_25
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2017
    AND age BETWEEN 0 AND 24        -- under-25 population
  GROUP BY
    country_code
),
total_pop AS (
  -- total population (both sexes) in 2017
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(midyear_population) AS total_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2017
  GROUP BY
    country_code
)
SELECT
  t.country_name,
  SAFE_DIVIDE(u.pop_under_25, t.total_population) * 100 AS percent_population_under_25
FROM
  total_pop AS t
JOIN
  under25 AS u
USING (country_code)
ORDER BY
  percent_population_under_25 DESC
LIMIT 1;