-- COVID-19 confirmed cases on 2020-04-20 and cases per 100,000 inhabitants (2020 population)
WITH country_map AS (
  -- Map the country names used in the JHU table to ISO3 country codes used by World Bank
  SELECT 'US'      AS jhu_country, 'United States' AS wb_country, 'USA' AS country_code UNION ALL
  SELECT 'France'  , 'France'       , 'FRA' UNION ALL
  SELECT 'China'   , 'China'        , 'CHN' UNION ALL
  SELECT 'Italy'   , 'Italy'        , 'ITA' UNION ALL
  SELECT 'Spain'   , 'Spain'        , 'ESP' UNION ALL
  SELECT 'Germany' , 'Germany'      , 'DEU' UNION ALL
  SELECT 'Iran'    , 'Iran, Islamic Rep.' , 'IRN'
),
-- Total confirmed cases per country on 2020-04-20
cases AS (
  SELECT
    country_region AS jhu_country,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE
    date = '2020-04-20'
    AND country_region IN (SELECT jhu_country FROM country_map)
  GROUP BY country_region
),
-- 2020 total population per country from World Bank
pop AS (
  SELECT
    country_code,
    value AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'SP.POP.TOTL'
    AND year = 2020
)
SELECT
  cm.wb_country            AS country,
  c.confirmed_cases,
  p.population_2020,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k
FROM country_map AS cm
JOIN cases c ON c.jhu_country = cm.jhu_country
JOIN pop   p ON p.country_code = cm.country_code
ORDER BY country;