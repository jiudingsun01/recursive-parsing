-- Country with the highest share of population under 25 years in 2017
WITH under25 AS (
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(
        population_age_0  + population_age_1  + population_age_2  + population_age_3  + population_age_4 +
        population_age_5  + population_age_6  + population_age_7  + population_age_8  + population_age_9 +
        population_age_10 + population_age_11 + population_age_12 + population_age_13 + population_age_14 +
        population_age_15 + population_age_16 + population_age_17 + population_age_18 + population_age_19 +
        population_age_20 + population_age_21 + population_age_22 + population_age_23 + population_age_24
    ) AS pop_under_25
  FROM `bigquery-public-data.census_bureau_international.midyear_population_age_sex`
  WHERE year = 2017
    AND sex IN ('Male','Female')          -- keep both sexes, exclude possible totals
  GROUP BY country_code
),
total_pop AS (
  SELECT
    country_code,
    midyear_population AS total_pop
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2017
)
SELECT
  u.country_name,
  SAFE_DIVIDE(CAST(u.pop_under_25 AS FLOAT64), CAST(t.total_pop AS FLOAT64))*100 AS percent_under_25
FROM under25 AS u
JOIN total_pop AS t
  ON u.country_code = t.country_code
ORDER BY percent_under_25 DESC
LIMIT 1;