-- Top 10 countries in 2020 by highest share of population under 20 years old
WITH under20 AS (
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(population) AS pop_under20
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2020
    AND age < 20                      -- ages 0-19 inclusive
  GROUP BY country_code
),
totals AS (
  SELECT
    country_code,
    midyear_population AS total_pop
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2020
)

SELECT
  u.country_name,
  u.pop_under20 AS population_under_20,
  t.total_pop   AS total_population,
  ROUND(u.pop_under20 / t.total_pop * 100, 4) AS pct_under_20
FROM under20 u
JOIN totals t USING (country_code)
WHERE t.total_pop > 0
ORDER BY pct_under_20 DESC
LIMIT 10;