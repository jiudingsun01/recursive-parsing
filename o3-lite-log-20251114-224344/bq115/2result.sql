-- Country with the highest share of population younger than 25 in 2017
WITH pop_u25 AS (
  SELECT
    country_code,
    SUM(midyear_population) AS pop_under_25
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population_5yr_age_sex`
  WHERE
    year = 2017
    AND total_flag = 'A'        -- individual 5-year age groups
    AND starting_age < 25       -- 0–4, 5–9, 10–14, 15–19, 20–24
  GROUP BY
    country_code
),
pop_total AS (
  SELECT
    country_code,
    country_name,
    midyear_population AS total_pop
  FROM
    `bigquery-public-data.census_bureau_international.midyear_population`
  WHERE
    year = 2017
)
SELECT
  pt.country_name,
  ROUND( (pu.pop_under_25 / pt.total_pop) * 100 , 4) AS percent_under_25
FROM
  pop_u25 pu
JOIN
  pop_total pt
USING (country_code)
WHERE
  pt.total_pop > 0
ORDER BY
  percent_under_25 DESC
LIMIT 1;