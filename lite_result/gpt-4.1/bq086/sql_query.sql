SELECT
  wb.country AS country,
  wb.country_code AS country_code,
  wb.year_2018 AS population_2018,
  covid.cumulative_confirmed AS cumulative_confirmed_cases,
  SAFE_DIVIDE(covid.cumulative_confirmed, wb.year_2018) * 100 AS percent_pop_confirmed
FROM (
  SELECT
    country_code,
    country_name,
    cumulative_confirmed
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    aggregation_level = 0
    AND date = '2020-06-30'
) covid
JOIN `bigquery-public-data.world_bank_global_population.population_by_country` wb
  ON covid.country_code = wb.country_code
WHERE wb.year_2018 IS NOT NULL
ORDER BY percent_pop_confirmed DESC