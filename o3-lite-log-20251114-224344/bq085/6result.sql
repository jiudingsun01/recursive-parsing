-- Total confirmed COVID-19 cases on 2020-04-20 
-- and cases per 100,000 inhabitants (2020 population)
WITH covid AS (
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE
    date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
-- map country names used in the JHU table to ISO-3 country codes
country_map AS (
  SELECT 'US'      AS country_region, 'USA' AS iso3 UNION ALL
  SELECT 'France'  , 'FRA' UNION ALL
  SELECT 'China'   , 'CHN' UNION ALL
  SELECT 'Italy'   , 'ITA' UNION ALL
  SELECT 'Spain'   , 'ESP' UNION ALL
  SELECT 'Germany' , 'DEU' UNION ALL
  SELECT 'Iran'    , 'IRN'
),
population AS (
  SELECT
    country_code AS iso3,
    value        AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
)
SELECT
  c.country_region        AS country,
  c.confirmed_cases       AS total_confirmed_cases,
  p.population_2020,
  ROUND( (c.confirmed_cases / p.population_2020) * 100000 , 4) AS cases_per_100k
FROM covid AS c
JOIN country_map AS m
  ON c.country_region = m.country_region
JOIN population AS p
  ON m.iso3 = p.iso3
ORDER BY country;