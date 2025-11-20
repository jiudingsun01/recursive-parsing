WITH under25 AS (
  -- Population younger than 25 (ages 0-24, both sexes) in 2017
  SELECT
    country_code,
    SUM(population) AS under25_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population_agespecific`
  WHERE year = 2017
    AND age < 25
  GROUP BY country_code
),
tot_pop AS (
  -- Total population (both sexes, all ages) in 2017
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,
    SUM(midyear_population) AS total_population
  FROM `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE year = 2017
  GROUP BY country_code
),
share_under25 AS (
  -- Compute percentage of population under 25 for each country
  SELECT
    t.country_name,
    u.under25_population / t.total_population * 100 AS pct_under25
  FROM under25 u
  JOIN tot_pop t USING (country_code)
  WHERE t.total_population > 0
)
-- Country with the highest share of population under 25 in 2017
SELECT
  country_name,
  pct_under25
FROM
  share_under25
ORDER BY
  pct_under25 DESC
LIMIT 1;