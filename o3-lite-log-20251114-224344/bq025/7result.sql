-- Top 10 countries in 2020 by share of population that is younger than 20
WITH population_under_20 AS (
  SELECT
    country_code,
    country_name,
    SUM(
        population_age_0  + population_age_1  + population_age_2  + population_age_3  + population_age_4 +
        population_age_5  + population_age_6  + population_age_7  + population_age_8  + population_age_9 +
        population_age_10 + population_age_11 + population_age_12 + population_age_13 + population_age_14 +
        population_age_15 + population_age_16 + population_age_17 + population_age_18 + population_age_19
    ) AS pop_under_20
  FROM `bigquery-public-data.census_bureau_international.midyear_population_age_sex`
  WHERE year = 2020
  GROUP BY country_code, country_name
),
total_population AS (
  SELECT
    country_code,
    country_name,
    midyear_population AS total_pop
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2020
)
SELECT
  tp.country_name,
  pu.pop_under_20                          AS population_under_20,
  tp.total_pop                             AS total_midyear_population,
  ROUND(100 * pu.pop_under_20 / tp.total_pop, 4) AS percent_under_20
FROM population_under_20 pu
JOIN total_population tp
  USING (country_code, country_name)
WHERE tp.total_pop > 0
ORDER BY percent_under_20 DESC
LIMIT 10;