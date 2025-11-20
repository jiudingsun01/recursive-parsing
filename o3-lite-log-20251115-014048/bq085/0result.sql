WITH target_countries AS (
  -- Mapping between JHU country names and World Bank ISO codes
  SELECT 'US'      AS jhu_country, 'USA' AS wb_country_code UNION ALL
  SELECT 'France'  , 'FRA'                   UNION ALL
  SELECT 'China'   , 'CHN'                   UNION ALL
  SELECT 'Italy'   , 'ITA'                   UNION ALL
  SELECT 'Spain'   , 'ESP'                   UNION ALL
  SELECT 'Germany' , 'DEU'                   UNION ALL
  SELECT 'Iran'    , 'IRN'
),
-- Total confirmed cases on 2020-04-20 (summing provincial rows when present)
covid AS (
  SELECT
    country_region AS jhu_country,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = DATE '2020-04-20'
    AND country_region IN (SELECT jhu_country FROM target_countries)
  GROUP BY jhu_country
),
-- 2020 population from World Bank (total population, SP.POP.TOTL)
population AS (
  SELECT
    country_code,
    SUM(value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE year = 2020
    AND indicator_code = 'SP.POP.TOTL'
    AND country_code IN (SELECT wb_country_code FROM target_countries)
  GROUP BY country_code
)
SELECT
  t.jhu_country                         AS country,
  c.confirmed_cases,
  p.population_2020,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k
FROM target_countries t
JOIN covid      c ON c.jhu_country   = t.jhu_country
JOIN population p ON p.country_code  = t.wb_country_code
ORDER BY country;