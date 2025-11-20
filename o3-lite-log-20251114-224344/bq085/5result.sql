-- Total confirmed COVID-19 cases on 2020-04-20
-- and cases per 100,000 people (using 2020 total population)

WITH population_2020 AS (
  SELECT
    country_code,
    country_name,
    MAX(value) AS population_2020          -- there should be only one row, but use MAX for safety
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
  GROUP BY country_code, country_name
),
covid_cases AS (
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases_20200420
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
country_mapping AS (
  SELECT 'US'      AS country_region, 'USA' AS country_code UNION ALL
  SELECT 'France',  'FRA' UNION ALL
  SELECT 'China',   'CHN' UNION ALL
  SELECT 'Italy',   'ITA' UNION ALL
  SELECT 'Spain',   'ESP' UNION ALL
  SELECT 'Germany', 'DEU' UNION ALL
  SELECT 'Iran',    'IRN'
)

SELECT
  p.country_name                                            AS country,
  c.confirmed_cases_20200420                                 AS total_confirmed_cases,
  ROUND(c.confirmed_cases_20200420 / p.population_2020 * 100000, 4)
                                                            AS cases_per_100k_population
FROM country_mapping m
JOIN covid_cases     c USING (country_region)
JOIN population_2020 p USING (country_code)
ORDER BY country;