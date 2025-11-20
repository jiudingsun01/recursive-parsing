WITH
-- 1. Total population (all ages, both sexes) in 2017
totals AS (
  SELECT
    country_code,
    MAX(country_name) AS country_name,
    SUM(midyear_population) AS total_pop
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population_5yr_age_sex`
  WHERE
    year = 2017
    AND total_flag = '*'          -- total, all ages
  GROUP BY
    country_code
),
-- 2. Population aged 0-24 in 2017 (five-year groups 0-4 … 20-24)
under25 AS (
  SELECT
    country_code,
    SUM(midyear_population) AS under25_pop
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population_5yr_age_sex`
  WHERE
    year = 2017
    AND total_flag = 'A'          -- individual 5-year age groups
    AND age_group_indicator = '-' -- closed 5-year intervals
    AND starting_age < 25
  GROUP BY
    country_code
)
-- 3. Compute percentage and return the country with the highest value
SELECT
  t.country_name,
  ROUND(u.under25_pop / t.total_pop * 100, 4) AS percent_under_25
FROM
  totals AS t
JOIN
  under25 AS u
USING (country_code)
WHERE
  t.total_pop > 0
ORDER BY
  percent_under_25 DESC
LIMIT 1;