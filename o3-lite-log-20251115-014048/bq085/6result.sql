WITH covid AS (
  -- Total confirmed cases per country on 2020-04-20
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
pop AS (
  -- 2020 total population from World Bank (indicator SP.POP.TOTL)
  SELECT
    country_code,
    SUM(value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
  GROUP BY country_code
),
mapping AS (
  -- Bridge JHU country names to World Bank ISO3 codes
  SELECT 'US'      AS country_region, 'USA' AS country_code UNION ALL
  SELECT 'France'  , 'FRA' UNION ALL
  SELECT 'China'   , 'CHN' UNION ALL
  SELECT 'Italy'   , 'ITA' UNION ALL
  SELECT 'Spain'   , 'ESP' UNION ALL
  SELECT 'Germany' , 'DEU' UNION ALL
  SELECT 'Iran'    , 'IRN'
)
SELECT
  m.country_region                     AS country,
  c.confirmed_cases,
  p.population_2020,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k
FROM mapping AS m
LEFT JOIN covid AS c ON c.country_region = m.country_region
LEFT JOIN pop   AS p ON p.country_code   = m.country_code
ORDER BY country;