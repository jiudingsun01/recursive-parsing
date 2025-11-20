WITH country_map AS (
  -- Mapping between JHU country names and World Bank ISO3 codes
  SELECT 'US'      AS jhu_country, 'USA' AS iso3 UNION ALL
  SELECT 'France'  AS jhu_country, 'FRA' UNION ALL
  SELECT 'China'   AS jhu_country, 'CHN' UNION ALL
  SELECT 'Italy'   AS jhu_country, 'ITA' UNION ALL
  SELECT 'Spain'   AS jhu_country, 'ESP' UNION ALL
  SELECT 'Germany' AS jhu_country, 'DEU' UNION ALL
  SELECT 'Iran'    AS jhu_country, 'IRN'
),
-- 1. Total confirmed cases on 2020-04-20
cases AS (
  SELECT
    country_region        AS jhu_country,
    SUM(confirmed)        AS total_confirmed
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE
    date = DATE '2020-04-20'
    AND country_region IN (SELECT jhu_country FROM country_map)
  GROUP BY jhu_country
),
-- 2. 2020 population from World Bank (total population, indicator SP.POP.TOTL)
population AS (
  SELECT
    country_code AS iso3,
    SUM(value)   AS population_2020          -- sum of all relevant population entries (only one per country, but SUM keeps logic general)
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN (SELECT iso3 FROM country_map)
  GROUP BY iso3
)
-- 3. Combine and compute cases per 100,000 people
SELECT
  cm.jhu_country                    AS country,
  c.total_confirmed                 AS confirmed_cases,
  p.population_2020                 AS population_2020,
  ROUND(c.total_confirmed / p.population_2020 * 100000, 4) AS cases_per_100k
FROM country_map cm
LEFT JOIN cases      c ON cm.jhu_country = c.jhu_country
LEFT JOIN population p ON cm.iso3        = p.iso3
ORDER BY country;