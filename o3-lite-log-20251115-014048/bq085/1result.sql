WITH confirmed_cases AS (
  -- total confirmed cases on 2020-04-20
  SELECT
    country_region               AS country,
    SUM(confirmed)               AS total_confirmed
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
population_2020 AS (
  -- 2020 total population from World Bank WDI
  SELECT
    country_code,
    value AS pop_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
),
name_code_map AS (
  -- bridge JHU country names to ISO-3 codes used by WDI
  SELECT 'US'      AS country, 'USA' AS country_code UNION ALL
  SELECT 'France'  AS country, 'FRA' AS country_code UNION ALL
  SELECT 'China'   AS country, 'CHN' AS country_code UNION ALL
  SELECT 'Italy'   AS country, 'ITA' AS country_code UNION ALL
  SELECT 'Spain'   AS country, 'ESP' AS country_code UNION ALL
  SELECT 'Germany' AS country, 'DEU' AS country_code UNION ALL
  SELECT 'Iran'    AS country, 'IRN' AS country_code
)
SELECT
  n.country,
  c.total_confirmed,
  ROUND( (c.total_confirmed / p.pop_2020) * 100000 , 4) AS cases_per_100k_population
FROM name_code_map AS n
JOIN confirmed_cases AS c
  ON n.country = c.country
JOIN population_2020 AS p
  ON n.country_code = p.country_code
ORDER BY n.country;