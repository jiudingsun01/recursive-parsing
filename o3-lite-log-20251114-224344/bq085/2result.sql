WITH country_map AS (
  SELECT 'US'      AS country_region, 'USA' AS country_code, 'United States' AS country UNION ALL
  SELECT 'France'  , 'FRA' , 'France'        UNION ALL
  SELECT 'China'   , 'CHN' , 'China'         UNION ALL
  SELECT 'Italy'   , 'ITA' , 'Italy'         UNION ALL
  SELECT 'Spain'   , 'ESP' , 'Spain'         UNION ALL
  SELECT 'Germany' , 'DEU' , 'Germany'       UNION ALL
  SELECT 'Iran'    , 'IRN' , 'Iran'
),

-- Confirmed COVID-19 cases on 2020-04-20
cases AS (
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN (SELECT country_region FROM country_map)
  GROUP BY country_region
),

-- 2020 total population from World Bank (indicator SP.POP.TOTL)
population AS (
  SELECT
    country_code,
    SUM(value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
  GROUP BY country_code
)

-- Final result: cases and cases per 100,000 people
SELECT
  m.country                                   AS country,
  c.confirmed_cases                           AS total_confirmed_cases,
  p.population_2020                           AS population_2020,
  ROUND(c.confirmed_cases * 100000.0 / p.population_2020, 4) AS cases_per_100k
FROM country_map AS m
JOIN cases      AS c ON m.country_region = c.country_region
JOIN population AS p ON m.country_code   = p.country_code
ORDER BY country;