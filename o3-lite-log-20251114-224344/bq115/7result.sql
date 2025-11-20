-- Country with the highest share of population below 25 years (year 2017)
WITH pop_2017 AS (
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(CASE WHEN age <= 24 THEN population ELSE 0 END) AS pop_under_25,
    SUM(population)                                   AS total_pop
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2017
  GROUP BY country_code
),
share_under25 AS (
  SELECT
    country_name,
    100 * SAFE_DIVIDE(pop_under_25, total_pop) AS pct_under_25
  FROM pop_2017
)
SELECT
  country_name,
  pct_under_25
FROM share_under25
ORDER BY pct_under_25 DESC
LIMIT 1;