-- Country with the highest share of population younger than 25 years in 2017
WITH under25 AS (
  SELECT
    country_code,
    SUM(population) AS pop_under25
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2017
    AND age < 25
  GROUP BY country_code
),
total AS (
  SELECT
    country_code,
    midyear_population AS total_pop
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2017
)
SELECT
  cn.country_name,
  u.pop_under25,
  t.total_pop,
  100 * u.pop_under25 / t.total_pop AS pct_population_under_25
FROM under25 u
JOIN total t USING (country_code)
JOIN `bigquery-public-data.census_bureau_international.country_names_area` AS cn
  USING (country_code)
WHERE t.total_pop > 0
ORDER BY pct_population_under_25 DESC
LIMIT 1;